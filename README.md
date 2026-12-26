# WISHUB

Loader multi-map untuk panel Roblox. Loader membaca `game.PlaceId`, memilih payload yang cocok secara otomatis, lalu mengambil, mendekripsi, dan menjalankan panel map itu saja. Tidak ada menu pilih map.

## Pemakaian

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua?t=" .. os.time()))()
```

Atau tempel isi `loader.lua` ke executor. Jalankan perintah yang sama di map yang didukung; map dikenali dari `PlaceId`.

## Map yang didukung

| Map | PlaceId | Payload | Panel | Cleanup |
| --- | --- | --- | --- | --- |
| THE BUNKER | `133943904733338` | `payloads/bunker.enc` | `F3` toggle; tab `1`-`7`: DANCE, WARNA, SALJU, SOSIAL, BILLIARD, KARTU, INFO | `getgenv().__BunkerVisualCleanup()` |
| HUTAN [Voice Chat] | `17577256698` | `payloads/hutan.enc` | `F2` panel; `F6` ESP; `F7` speed; `F8` fly; `F9` mic | `getgenv().__HutanCheat.unload()` |
| KAMPUNG NELAYAN | `99290418339234` | `payloads/kampung.enc` | `RightControl` toggle; tab GERAK, SURVIVAL, FARM, REMOTE, INFO | `getgenv().__KampungNelayanCleanup()` |
| CIDRO JANJI | `112171352246014` | `payloads/cidro.enc` | `F2` toggle; tab DONASI, CARRY, VISUAL, TOOLS, REMOTE, INFO | `getgenv().__CidroTrollCleanup()` |

Ringkasan tiap panel:

- **THE BUNKER** - panel visual: dance/emote, warna tool, bola salju, sosial/carry, billiard solver, live `CardRemote` + UNO lokal, info/read-only. Fitur otomatis default OFF; tidak ada remote dikirim saat load.
- **HUTAN [Voice Chat]** - ESP, speed, fly, noclip, teleport/attach pemain, troll, mic/VC bypass. Detail dan daftar API lengkap ada di [docs/hutan.md](docs/hutan.md). API `getgenv().__HutanCheat`.
- **KAMPUNG NELAYAN** - panel survival/remote/farm. Semua fitur default OFF; tidak ada remote dikirim saat load. API `getgenv().__KampungNelayan`.
- **CIDRO JANJI** - panel donasi, carry, visual, tools, dan remote update. Semua kontrol mulai OFF; spam hanya berjalan setelah dinyalakan. API `getgenv().__CidroTrollAFK` dan `getgenv().__CidroTrollSign`.

Status verifikasi tiap fitur mengikuti header/payload masing-masing panel; payload di repo ini memakai protokol yang sudah diukur, bukan nama remote atau format tebakan.

## Cara kerja

1. Loader membaca `game.PlaceId`.
2. Jika map ada di tabel `MAPS`, loader hanya mengunduh `payloads/<key>.enc` dari repo ini (cache-buster `?t=<os.time()>`), mendekripsi di memori, compile dengan `loadstring`, lalu menjalankan dengan `pcall`.
3. Jika map belum didukung: loader menulis warning berisi `PlaceId` dan daftar map yang didukung, tanpa mengunduh payload dan tanpa menjalankan apa pun.
4. Jika HTTP gagal dan `readfile` tersedia, loader mencoba fallback `wishub_<key>.enc` (khusus Hutan juga mencoba `wishub.enc` lama).

## File

- `loader.lua` - deteksi `PlaceId`, fetch, dekripsi, compile, run.
- `payloads/hutan.enc`, `payloads/bunker.enc`, `payloads/kampung.enc`, `payloads/cidro.enc` - payload terenkripsi (base64 dari byte stream XOR).
- `docs/hutan.md` - detail panel Hutan.

Tidak ada source plaintext panel di repo ini. Key di loader hanya obfuscation base64/XOR, bukan enkripsi kriptografis.
