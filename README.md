# WISHUB

Loader multi-map untuk panel Roblox. Loader membaca `game.PlaceId`, memilih payload yang cocok secara otomatis, menampilkan loading screen fullscreen bergaya WISHUB, lalu mengambil, mendekripsi, memverifikasi, dan menjalankan panel map itu saja. Tidak ada menu pilih map.

## Pemakaian

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua?t=" .. os.time()))()
```

Atau tempel isi `loader.lua` ke executor. Jalankan perintah yang sama di map yang didukung; map dikenali dari `PlaceId`.

## Map yang didukung

| Map | PlaceId | Payload | Panel | Cleanup |
| --- | --- | --- | --- | --- |
| THE BUNKER | `133943904733338` | `payloads/bunker.enc` | `F5` toggle; tab `1`-`7`: DANCE, WARNA, SALJU, SOSIAL, BILLIARD, KARTU, INFO | `getgenv().__BunkerVisualCleanup()` |
| HUTAN [Voice Chat] | `17577256698` | `payloads/hutan.enc` | `F5` panel; `F6` ESP; `F7` speed; `F8` fly; `F9` mic | `getgenv().__HutanCheat.unload()` |
| KAMPUNG NELAYAN | `99290418339234` | `payloads/kampung.enc` | `F5` toggle; tab GERAK, SURVIVAL, FARM, REMOTE, INFO | `getgenv().__KampungNelayanCleanup()` |
| CIDRO JANJI | `112171352246014` | `payloads/cidro.enc` | `F5` toggle; tab DONASI, CARRY, VISUAL, TOOLS, REMOTE, INFO | `getgenv().__CidroTrollCleanup()` |

Semua panel: tombol buka/tutup `F5`, header bisa digeser (ada penanda `GESER`), dan tampilan kartun yang rapi - permukaan krem, kartu putih dengan garis tepi navy, tombol sekunder bergaris tipis lembut, tombol aksi utama bergaris navy tebal, sudut bulat, judul `FredokaOne`, warna header per map (Bunker kuning, Hutan mint, Kampung biru langit, Cidro oranye). Kolom kiri dan kanan tiap halaman sejajar dengan margin 14 px.

Ringkasan tiap panel:

- **THE BUNKER** - panel visual: dance/emote, warna tool, bola salju, sosial/carry, billiard solver, live `CardRemote` + UNO lokal, info/read-only. Fitur otomatis default OFF; tidak ada remote dikirim saat load. Jeda main: UNO `AUTO MAIN` 2.5 dtk antar kirim, bot UNO lokal 1.4-2.2 dtk per giliran, billiard `AUTO PLAY` jeda pikir acak default 3.0-8.0 dtk (bisa diubah 0-60 dtk di panel).
- **HUTAN [Voice Chat]** - ESP, speed, fly, noclip, teleport/attach pemain, troll, mic/VC bypass. Detail dan daftar API lengkap ada di [docs/hutan.md](docs/hutan.md). API `getgenv().__HutanCheat`. Splash internal Hutan dilewati saat dijalankan lewat loader ini karena loading screen loader yang dipakai.
- **KAMPUNG NELAYAN** - panel survival/remote/farm. Semua fitur default OFF; tidak ada remote dikirim saat load. API `getgenv().__KampungNelayan`.
- **CIDRO JANJI** - panel donasi, carry, visual, tools, dan remote update. Semua kontrol mulai OFF; spam hanya berjalan setelah dinyalakan. API `getgenv().__CidroTrollAFK` dan `getgenv().__CidroTrollSign`.

Status verifikasi tiap fitur mengikuti header/payload masing-masing panel; payload di repo ini memakai protokol yang sudah diukur, bukan nama remote atau format tebakan.

## Cara kerja

1. Loader membaca `game.PlaceId`.
2. Jika map ada di tabel `MAPS`, loader menjalankan shield anti-Dex (lihat di bawah), lalu menampilkan loading screen fullscreen: langsung menyebut nama map yang terdeteksi, emblem/icon map, PlaceId, progress bar, persen, dan 4 tahap (ambil payload, dekripsi XTEA-CTR, verifikasi tag, siap dijalankan).
3. Payload diunduh dari `payloads/<key>.enc` (cache-buster `?t=<os.time()>`, fallback URL tanpa query), didekripsi di memori, dicek panjang + tag integritas, baru di-`loadstring` dan dijalankan dengan `pcall`.
4. Jika map belum didukung: loader menulis warning berisi `PlaceId` dan daftar map yang didukung, tanpa mengunduh payload dan tanpa menjalankan apa pun.
5. Jika HTTP gagal dan `readfile` tersedia, loader mencoba fallback `wishub_<key>.enc` (khusus Hutan juga mencoba `wishub.enc` lama).
6. Loading screen tampil minimal `3.6` detik (plus waktu fetch; total sekitar 4 detik) dan selalu dihancurkan di semua jalur keluar (sukses maupun gagal).

## Loading screen

- Dibuat setelah `PlaceId` cocok, sebelum fetch; durasi minimal `3.6` detik supaya terasa disengaja, lalu panel muncul otomatis.
- Fullscreen, gaya WISHUB sendiri (bukan kartun): latar gelap bergradasi dengan glow warna map, brand `WISHUB / AUTO-DETECT LOADER` di kiri atas, emblem map di tengah (huruf besar map `B`/`H`/`K`/`C` dalam tile berbingkai warna map), chip `MAP TERDETEKSI - 01/02/03/04`, nama map besar, metadata tag + PlaceId, status bergerak dengan titik-titik, progress bar ber-tween, persen, dan langkah `0 / 4` sampai `4 / 4`.
- Warna aksen mengikuti map: Bunker kuning, Hutan mint, Kampung biru langit, Cidro oranye.
- Kalau fetch/verifikasi/compile gagal, status berubah merah, persen menjadi `X`, ditahan `0.7` detik, lalu ditutup.
- Kalau `gethui`/`PlayerGui` tidak tersedia (misalnya mock offline), loading dilewati dan panel tetap jalan.

## Shield anti-Dex

Yang benar-benar dilakukan loader (bukan klaim "tidak bisa di-dex"):

- Cek hook: `debug.getinfo` pada `loadstring`, `getgenv`, dan `game.HttpGet`; kalau source function mengandung nama Dex (`DarkDex`, `DexExplorer`, `DexUI`, `dexexplorer`, dll.), payload tidak dijalankan dan loader return `false, "antidex"`.
- Cek `getgenv()`: key bernama Dex yang berisi table/function dianggap hook.
- Sweep GUI: anak `CoreGui` dan `PlayerGui` dengan nama Dex-like berkelas `ScreenGui`/`Folder`/`Frame` dihancurkan sebelum load dan sekali lagi sebelum panel jalan.
- Watchdog: selama sesi berjalan, tiap 1 detik sweep diulang dan GUI Dex baru dihapus lokal.
- API: `getgenv().__WishubShield.stop()` menghentikan watchdog, `getgenv().__WishubShield.sweep()` menjalankan sweep manual.

Batasnya: shield ini menangkap hook dan GUI yang sudah dikenal namanya. Loader tetap bisa dibaca siapa pun yang mengunduhnya, dan memori proses tetap bisa di-dump dengan tool yang cukup kuat. Kunci disimpan di loader.

## Format payload v2

Header satu baris diikuti body base64:

```
WISHUB2|<key>|<salt8hex>|<nonce16hex>|<len>|<tag8hex>\n<base64>
```

- Cipher: XTEA-CTR 32 ronde per blok 8 byte; nonce 64-bit diambil dari header.
- Kunci 128-bit diturunkan dari `MASTER` (24 byte di `loader.lua`), nama map, `PlaceId`, dan salt header lewat FNV-1a + mixing.
- Tag: FNV-1a 32-bit atas `key|PlaceId|salt|` + seluruh source plaintext. Tag dicek sebelum `loadstring`; payload yang diubah atau dipakai di map lain ditolak (`false, "integrity"` / `"header"`).
- Setelah `loadstring`, variabel source dan cipher di-nil-kan.

XTEA-CTR + tag + shield adalah obfuscation berlapis untuk menyulitkan dump langsung dari file `.enc` atau `HttpGet`, bukan enkripsi standar industri dan bukan jaminan anti-decompile.

## File

- `loader.lua` - deteksi `PlaceId`, shield anti-Dex, loading screen, fetch, dekripsi, verifikasi, compile, run, watchdog.
- `payloads/hutan.enc`, `payloads/bunker.enc`, `payloads/kampung.enc`, `payloads/cidro.enc` - payload format `WISHUB2` (XTEA-CTR + tag FNV-1a, body base64).
- `docs/hutan.md` - detail panel Hutan.

Tidak ada source plaintext panel di repo ini.
