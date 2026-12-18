#Requires -Version 5.1
<#
.SYNOPSIS
    Detecta colisiones entre parametros [switch] y asignaciones a variables del mismo nombre.

.DESCRIPTION
    Usa el AST de PowerShell para revisar todos los scripts .ps1 del repositorio.
    En PowerShell los nombres de variables no distinguen mayusculas y los
    parametros [switch] son variables tipadas: asignar un objeto a una variable
    con el mismo nombre provoca un error en tiempo de ejecucion.

    Devuelve exit 1 si encuentra cualquier colision, listando fichero y linea.
#>

[CmdletBinding()]
param(
    [string]$RootDir = ''
)

$ErrorActionPreference = 'Stop'

if (-not $RootDir) {
    $RootDir = Resolve-Path (Join-Path $PSScriptRoot '..')
}

function Get-SwitchParamNames {
    param($ParamBlock)
    $names = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if (-not $ParamBlock) { return $names }
    foreach ($p in $ParamBlock.Parameters) {
        $isSwitch = $false
        foreach ($attr in $p.Attributes) {
            if ($attr -is [System.Management.Automation.Language.TypeConstraintAst]) {
                $tName = $attr.TypeName.Name
                if ($tName -ieq 'switch' -or $tName -ieq 'SwitchParameter' -or $tName -ieq 'System.Management.Automation.SwitchParameter') {
                    $isSwitch = $true
                    break
                }
            }
        }
        if ($isSwitch -and $p.Name -and $p.Name.VariablePath) {
            [void]$names.Add($p.Name.VariablePath.UserPath)
        }
    }
    return $names
}

function Test-ScopeCollisions {
    param(
        [string]$FilePath,
        $ScopeAst,
        $SwitchNames,
        [System.Collections.Generic.List[string]]$Violations
    )
    if ($SwitchNames.Count -eq 0) { return }

    # Recorrer descendientes sin entrar en FunctionDefinitionAst anidados (tienen su propio ambito local)
    $allAssignments = $ScopeAst.FindAll({
        param($node)
        if (-not ($node -is [System.Management.Automation.Language.AssignmentStatementAst])) { return $false }
        $parent = $node.Parent
        while ($null -ne $parent -and $parent -ne $ScopeAst) {
            if ($parent -is [System.Management.Automation.Language.FunctionDefinitionAst]) { return $false }
            $parent = $parent.Parent
        }
        return $true
    }, $true)

    foreach ($assign in $allAssignments) {
        $left = $assign.Left
        if ($left -is [System.Management.Automation.Language.ConvertExpressionAst]) {
            $left = $left.Child
        }
        if ($left -is [System.Management.Automation.Language.VariableExpressionAst]) {
            $varName = $left.VariablePath.UserPath
            if ($SwitchNames.Contains($varName)) {
                $line = $assign.Extent.StartLineNumber
                $Violations.Add(('{0}:{1}: asignacion a ${2} colisiona con el parametro [switch]' -f $FilePath, $line, $varName))
            }
        }
    }
}

$violations = New-Object System.Collections.Generic.List[string]
$psFiles = @(Get-ChildItem -Path $RootDir -Recurse -Filter '*.ps1' -File | Where-Object { $_.FullName -notmatch '[\\/](\.git|node_modules|dist)[\\/]' })

foreach ($file in $psFiles) {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) { continue }

    $relPath = $file.FullName.Substring($RootDir.ToString().Length).TrimStart('\', '/')
    $scriptSwitches = Get-SwitchParamNames -ParamBlock $ast.ParamBlock
    Test-ScopeCollisions -FilePath $relPath -ScopeAst $ast -SwitchNames $scriptSwitches -Violations $violations

    $functions = $ast.FindAll({
        param($node)
        $node -is [System.Management.Automation.Language.FunctionDefinitionAst]
    }, $true)
    foreach ($fn in $functions) {
        $fnSwitches = Get-SwitchParamNames -ParamBlock $fn.Body.ParamBlock
        Test-ScopeCollisions -FilePath $relPath -ScopeAst $fn.Body -SwitchNames $fnSwitches -Violations $violations
    }
}

if ($violations.Count -gt 0) {
    foreach ($v in $violations) {
        Write-Host ('[ERROR] ' + $v) -ForegroundColor Red
    }
    Write-Error ('Se encontraron ' + $violations.Count + ' colision(es) entre variables y parametros [switch].')
    exit 1
}

Write-Host ('OK: 0 colisiones de parametros [switch] en ' + $psFiles.Count + ' scripts PowerShell.') -ForegroundColor Green
exit 0
