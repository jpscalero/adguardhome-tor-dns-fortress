# Model zagrożeń

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Aktywa do ochrony

| Aktywo | Gdzie żyje | Skutek wycieku |
|---|---|---|
| Hasło panelu AdGuard | `config/.env` | Pełna kontrola nad DNS sieci |
| Klucz API Gemini | `config/.env` | Wydatki i zapytania w Twoim imieniu |
| Sól hashy domen | `data/ai_salt.txt` | Odwrócenie słownikowe wysłanych hashy |
| Historia zapytań | `data/`, `logs/` | Pełny profil przeglądania |
| Publiczny adres IP | Poza urządzeniem | Kojarzenie tożsamości |

## Przeciwnicy

| Przeciwnik | Możliwości | Co robi forteca |
|---|---|---|
| ISP z DPI | Widzi metadane, może blokować po SNI/DNS | DoH przez Tor + GoodbyeDPI |
| Zewnętrzny resolver | Widzi zapytania, jeśli jest używany jawnie | Profil `tor`: Quad9 DoH przez lokalny most i SOCKS5 (bez bezpośredniego połączenia); profil `privacy`: własny rekurencyjny Unbound |
| Lokalny malware bez uprawnień | Czyta pliki użytkownika, uruchamia procesy | ACL `.env`, reguły zapory, sentinel |
| Lokalny malware z uprawnieniami administratora | Wszystko | ACL, odtwarzanie usług, watchdog z powtarzaniem, strażnik, integralność SHA256 i zapora przychodząca. **Nie jest niezwyciężony**: zob. `LIMITS.md` |
| Odwiedzana strona | Widzi sesję, cookies, fingerprint | Jednolity fingerprint (RFP), izolowane cookies i wyłączone WebRTC; zalogowana sesja nadal identyfikuje |
| Spakowana aplikacja systemowa | Czyta pliki z odziedziczonym ACL | SID `S-1-15-3-...` jest usuwany z `.env` |
| Rozpoznanie lub wycieki w sieci LAN | Skan Nmap, SSH/RDP, WPAD, mDNS/LLMNR lub wyciek `:53`/`:853` | Utwardzenie LLMNR/NBT-NS/WPAD + pasywne wykrywanie Snort IDS (`config/local.rules`) z ograniczonym powiadomieniem przez Tor |
| Obserwator sieci w budynku | Wzorce ruchu | Padding Tora; opóźnienia nie da się ukryć |

## Powierzchnia ataku samego projektu

1. **Zaplanowane zadania z SYSTEM**: uruchamiają PowerShell ze stałej ścieżki. Jeśli
   użytkownik bez uprawnień może pisać w `C:\AdGuardHome`, może eskalować.
   Mitygacja: instalacja w ścieżce z ACL administratorów.
2. **Launchery `.vbs`/`.cmd`**: rozwiązują ścieżki względne; umieszczony
   obok `.cmd` zostałby uruchomiony. Mitygacja: priorytet ścieżek bezwzględnych i
   sprawdzenie istnienia przed uruchomieniem.
3. **Lokalne API AdGuard Home**: nasłuchuje na `127.0.0.1` z Basic Auth. Każdy
   lokalny proces, który odczyta `.env`, kontroluje DNS. Mitygacja: ograniczony ACL.
4. **Sentinel**: to jedyny komponent, który rozmawia z Internetem poza Torem.
   Mitygacja: `AI_MODE=aggregate` domyślnie, `off` dla zera wyjść i `local`
   dla Ollama.
5. **`icacls /restore`**: jeśli kopia ACL zostanie zmieniona, dostęp można rozszerzyć.
   Mitygacja: kopia znajduje się w `C:\AdGuardHome\config` z taką samą
   ochroną folderu.

## Założenia

- Urządzenie nie jest przejęte z uprawnieniami administratora.
- Użytkownik instaluje z konta administratora i nie udostępnia tego konta.
- Pliki binarne AdGuard Home i Tor pochodzą z oficjalnych źródeł.
- Zegar systemowy jest poprawny (DNSSEC i TLS od niego zależą).

## Poza zakresem

- Anonimowość wobec odwiedzanej strony.
- Ochrona przed globalnym przeciwnikiem, który koreluje ruch na krańcach sieci
  Tor (atak end-to-end).
- Cenzura blokująca jednocześnie Tor, DoH i GoodbyeDPI: w tym scenariuszu trzeba
  użyć bridge (`config/torrc.template`).
