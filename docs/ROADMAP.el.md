# Οδικός χάρτης

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Σχέδιο ανά εκδόσεις με κριτήρια εξόδου: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Τα ολοκληρωμένα βρίσκονται στο `CHANGELOG.md`. Εδώ μόνο ό,τι **λείπει**, κατά σειρά πραγματικού αντίκτυπου και με την αιτία του.

## Φάση 5 — Ανεξαρτησία από τρίτους

- [x] **Αναδρομικό προφίλ με `unbound`**: επίλυση από τη ρίζα χωρίς ανάθεση σε
      Quad9/Cloudflare. Υλοποιημένο στο `config/unbound.conf.template` και
      στο `scripts/setup-unbound.ps1` (loopback, DNSSEC, χωρίς αρχείο καταγραφής ερωτημάτων).
- [x] **Επιλογέας προφίλ** (`tor` / `privacy` / `speed` / `censorship`):
      το `scripts/apply-dns-profile.ps1` ξαναγράφει το μπλοκ upstream με
      αντίγραφο ασφαλείας, επικύρωση και rollback.
- [x] **Προγραμματισμένη εναλλαγή upstream** με έλεγχο ότι το νέο απαντά
      πριν την αλλαγή (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in με `UPSTREAM_ROTATION=1`).

## Φάση 6 — Παρατηρησιμότητα χωρίς τηλεμετρία

- [ ] Στατικό τοπικό πάνελ (HTML + JSON) με καθυστέρηση, hits, κατάσταση Tor και
      τελευταίες ειδοποιήσεις του sentinel.
- [ ] Εξαγωγέας μετρικών για Prometheus (μόνο τοπικά, χωρίς έξοδο).
- [x] Ειδοποιήσεις μέσω `ntfy`/Telegram όταν πέφτει το pipeline ή το Tor αλλάζει κύκλωμα
      (`scripts/fortress-alerts.ps1`, opt-in, χωρίς δεδομένα ερωτημάτων).

## Φάση 7 — Κάλυψη δοκιμών

- [ ] Δοκιμές των σεναρίων PowerShell με Pester (failsafe, ACL, installer
      `-DryRun`).
- [ ] Δοκιμές ενσωμάτωσης σε εικονική μηχανή Windows με προσομοιωμένο δίκτυο.
- [ ] Έλεγχος ότι το `install_fortress.ps1` είναι idempotent (δύο εκτελέσεις
      δεν πρέπει να διπλασιάζουν εργασίες ή κανόνες).

## Φάση 8 — Εύρος

- [ ] Πραγματική ισοτιμία Linux: μονάδες `systemd` για watchdog και failsafe, χωρίς Docker.
- [ ] Υποστήριξη Raspberry Pi / OpenWrt ως resolver ολόκληρου δικτύου.
- [ ] Οδηγός router: DHCP, VLAN επισκεπτών και DNS ανά συσκευή.

## Ιδέες που απορρίφθηκαν (και γιατί)

- **Αποκλεισμός QUIC/UDP 443**: σπάει το YouTube και μεγάλο μέρος του σύγχρονου web.
- **Διπλό VPN πάνω από Tor**: προσθέτει καθυστέρηση χωρίς βελτίωση της πραγματικής ανωνυμίας.
- **Συσκότιση της κίνησης του sentinel**: δεν προσφέρει τίποτα αν η λειτουργία `aggregate` αποτρέπει ήδη
  την αποστολή του domain.
