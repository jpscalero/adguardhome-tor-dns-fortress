# Προφίλ Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Ο πυρήνας του φρουρίου σε Linux: **AdGuard Home + γέφυρα DoH/HTTP2 + Tor**, με το DNS και το πάνελ
προσβάσιμα **μόνο από το `127.0.0.1` του host**.

## Εκκίνηση

```bash
cd docker
docker compose up -d --build
```

- Πάνελ: <http://127.0.0.1:3000>.

> **Πριν την πρώτη εκκίνηση, δημιούργησε τον διαχειριστή.** Με `users: []` το
> AdGuard Home **απενεργοποιεί την ταυτοποίηση** (αυτό απαντά το
> `--check-config`), οπότε το πάνελ μένει χωρίς σύνδεση. Ακούει μόνο στο
> `127.0.0.1`, αλλά κλείσε το έτσι κι αλλιώς:
>
> ```bash
> htpasswd -bnBC 10 "" "ο_κωδικός_σου" | tr -d ':\n'
> # επικόλλησε το hash στο docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Το αποθετήριο δεν περιέχει προεπιλεγμένα διαπιστευτήρια, σκόπιμα.
- DNS: `127.0.0.1:53` (UDP και TCP).

## Γιατί `0.0.0.0` μέσα και `127.0.0.1` έξω

Είναι δύο διαφορετικά επίπεδα και η σύγχυσή τους είναι το κλασικό λάθος:

| Επίπεδο | Τι κάνει | Τιμή |
|---|---|---|
| Μέσα στο container | Το AdGuard ακούει σε όλες τις διεπαφές ώστε να φτάνει η δημοσιευμένη θύρα | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| Στον host | Το Docker δημοσιεύει τη θύρα μόνο σε loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Αν άκουγε στο `127.0.0.1` εσωτερικά, η κίνηση που προωθεί το Docker θα έμπαινε
από τη διεπαφή του container (`eth0`) και κανείς δεν θα απαντούσε: το πάνελ και
το DNS θα έμεναν βουβά. Και αν η αντιστοίχιση του host ήταν `0.0.0.0:53`, θα
παρείχες DNS σε όλο το δίκτυο χωρίς να το θέλεις.

Γι' αυτό αυτό το προφίλ χρησιμοποιεί `docker/AdGuardHome.yaml` (με `0.0.0.0` +
`tor:9050`) και **όχι** `config/AdGuardHome.template.yaml`, που είναι για Windows

Γι' αυτό αυτό το προφίλ χρησιμοποιεί το `docker/AdGuardHome.yaml` μοιράζοντας τον χώρο ονομάτων δικτύου (`network_mode: "service:tor"`) με το `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), εξασφαλίζοντας μηδέν διαρροές DNS εκτός Tor και `fallback_dns: []`.
και ακούει σε loopback.

## Διαφορές με την εγκατάσταση Windows

| Συστατικό | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH μέσω Tor | Ναι | Ναι |
| DNSSEC | Ναι | Ναι |
| `.onion` μέσω DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Αυτοεπιδιορθούμενο watchdog | Ναι | Όχι (`restart: unless-stopped`) |
| Failsafe δικτύου | Ναι | Όχι (healthchecks + `restart`) |
| Sentinel AI / δόλωμα | Ναι | Δεν υλοποιήθηκε |
| GoodbyeDPI | Ναι | Δεν εφαρμόζεται |

## Σημειώσεις

- Ο proxy ρυθμίζεται με `http_proxy: socks5://tor:9050`; το όνομα `tor` το λύνει
  το εσωτερικό δίκτυο του Docker. Το `127.0.0.1:9050` **δεν** θα δούλευε εδώ:
  μέσα σε αυτό το container θα ήταν το ίδιο το AdGuard.
- Το `AdGuardHome.yaml` προσαρτάται με εγγραφή επειδή το AdGuard αποθηκεύει
  αμέσως αλλαγές ρυθμίσεων (φίλτρα, κανόνες). Είναι υπό έλεγχο εκδόσεων στο
  αποθετήριο, οπότε βλέπεις το diff με `git diff docker/AdGuardHome.yaml`.
- Το `tor-data` διατηρεί τα guards μεταξύ επανεκκινήσεων· αν θέλεις να τα
  ανανεώσεις: `docker compose down -v` (σβήνει και την cache του AdGuard).
- Έλεγχοι:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
