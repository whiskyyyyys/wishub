# WISHUB

Loader multi-map untuk panel Roblox. Loader membaca `game.PlaceId`, memilih payload yang cocok secara otomatis, menampilkan loading screen fullscreen bergaya WISHUB, lalu mengambil, mendekripsi, memverifikasi, dan menjalankan panel map itu saja. Loader tidak punya menu pilih map; `hub.lua` menambahkan UI hub 5 tab di atas loader yang sama, tetap mengunci cheat ke map yang sedang aktif, dan menyertakan panel mengambang `VC BYPASSER` (Bypass V1 / Bypass V2).

## Pemakaian

Langsung lewat loader (tanpa UI tambahan):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua?t=" .. os.time()))()
```

Lewat WISHUB Hub (UI sidebar gelap, memanggil `loader.lua` saat cheat dimuat):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/hub.lua?t=" .. os.time()))()
```

Atau tempel isi `loader.lua` / `hub.lua` ke executor. Jalankan perintah yang sama di map yang didukung; map dikenali dari `PlaceId`.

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

## WISHUB Hub (`hub.lua`)

UI hub asli WISHUB bergaya sidebar gelap: brand di kiri, topbar dengan chip map aktif, pill kecil saat diminimize, dan baris toast. Tidak ada kode, teks, atau aset dari hub pihak lain.

- **Home** - sapaan pemain, jam/tanggal, 4 kartu status (map terdeteksi, panel aktif, shield anti-Dex, aksen hub), kartu map aktif dengan tombol `Muat cheat` / `Unload panel` / `Salin PlaceId`, aksi cepat (`Muat cheat map ini`, `Unload panel aktif`, `VC Bypasser`, `Buka Commands`, `Refresh status`), dan info hub.
- **Cheats** - 4 kartu map (Bunker, Hutan, Kampung Nelayan, Cidro Janji). Hanya kartu map yang sedang aktif yang bisa memuat; tiga lainnya berchip `TERKUNCI` dan tombol salin `PlaceId`-nya. Detail map terpilih tampil di bawah. `Muat cheat` mengambil `loader.lua` dari repo ini (`?t=<os.time()>`) lalu menjalankannya, jadi auto-detect `PlaceId`, shield, dan loading screen tetap dari loader. `Unload panel` memanggil cleanup map (`__BunkerVisualCleanup`, `__HutanCheatCleanup` / `__HutanCheat.unload`, `__KampungNelayanCleanup`, `__CidroTrollCleanup`).
- **Commands** - kotak perintah + chip saran + log 80 baris. Perintah: `help`, `load`/`muat`, `unload`/`lepas`, `home`/`beranda`, `cheats`, `commands`, `music`, `settings`/`setelan`, `theme`/`tema <biru|ungu|hijau|emas|merah>`, `status`, `refresh`/`scan`, `clear`/`bersih`, `hide`/`tutup`, `open`/`buka`, `vc [1|2|on|off]`, `copy`/`salin <teks>`, `exit`/`keluar`.
- **Music** - input ID audio (angka atau `rbxassetid://...`), `Putar`/`Stop`, volume `-`/`+` 10% per klik (0-100%) lewat instance `Sound` di `SoundService`. Tidak ada file musik yang diunduh atau di-host hub.
- **Settings** - 5 tema aksen (Biru default, Ungu, Hijau, Emas, Merah), toggle animasi, siklus hotkey `K` -> `F2` -> `F4` -> `RightControl` (default `K`), simpan/reset konfigurasi, status `writefile`.

### VC Bypasser (`hub.lua` v1.1.0)

Panel mengambang `VC BYPASSER` di atas hub, terpisah dari window utama: tetap terlihat saat hub diminimize, judulnya bisa digeser, dan punya tombol tutup. Default tertutup; buka lewat tombol `VC Bypasser` di Home, perintah `vc`, chip `vc`, atau API `toggleVC`.

- **Item panel** - title bar `VC BYPASSER` + tombol tutup; segmented `Bypass V1` / `Bypass V2` dengan thumb geser dan catatan `Not supported on Xeno or Solara` (V1) atau `Second VCB` (V2); tombol `Execute Bypass` dengan status `BYPASSING...` lalu `BYPASSED`; tombol mic bulat 36x36 di kanan tombol eksekusi dengan ikon live/muted (merah saat muted). Ukuran panel 260x170 (280x170 di perangkat touch).
- **Bypass V1** - menunggu ikon mic bawaan (`CoreGui` `toggle_mic_mute`) tidak lagi memakai `Muted.png`, memanggil `VoiceChatService:leaveVoice()`, menunggu 3 dtk, menonaktifkan koneksi `VoiceChatInternal.StateChanged` mulai index 7 lewat `getconnections`, menunggu 3 dtk, memanggil `joinVoice()`, lalu `PublishPause(false)`. Setelah aktif, muncul HUD mic kaca 40x40 di posisi mic bawaan; klik HUD atau tombol mic panel untuk mute/unmute lewat `PublishPause`.
- **Bypass V2** - bila toggle mic bawaan belum ada, `joinVoice()` dulu lalu menunggu 1.5 dtk; setelah ikon mic terbaca live, menunggu 1 dtk, `leaveVoice()`, menunggu 2 dtk, menonaktifkan `StateChanged` index 7+, menunggu 2 dtk, `joinVoice()`, menunggu 1 dtk, lalu `PublishPause(true)`, menyembunyikan visual mic bawaan, dan memasang `WishubVCBController` (hit area `MicHitArea` 35x35 di posisi mic bawaan) yang ikonnya mengikuti state muted/live dan menyinkronkan `RedVoiceDot`.
- **Guard & pesan** - klik mic sebelum bypass: `Execute bypass first`; eksekusi ulang saat proses/aktif: `Already running` / `Already bypassed`; ganti versi saat bypass aktif: `A bypass is already on. Rejoin to switch versions`; layanan VoiceChat tidak ada: `VC Bypasser: VoiceChat tidak tersedia di game ini.`; gagal di tengah alur: `Bypass failed: ...` dan panel kembali ke `Execute Bypass`.
- **Cleanup** - `exit`, unload, atau menjalankan ulang `hub.lua` mengembalikan koneksi `StateChanged` yang dinonaktifkan, properti transparansi mic bawaan, visibilitas `RedVoiceDot`, serta menghapus `WishubVCBMicHud`/`WishubVCBController`. State machine berjalan lewat tick 0.25 dtk dan berhenti saat hub dihancurkan.
- **Perintah** - `vc` (toggle panel), `vc 1` / `vc 2` (pilih versi dan buka panel), `vc on` / `vc off`, `vc toggle`; alias `vcb`, `vcbypasser`, `vcb1`, `vcb2`. Argumen lain mengembalikan `false` dan mencatat cara pakai.
- **Status verifikasi** - lolos `luau-compile` dan mock offline (alur V1/V2, guard, kegagalan, cleanup); belum diverifikasi live di Roblox.

Konfigurasi disimpan ke `wishub_hub.cfg` (`theme`, `anim`, `hotkey`, `volume`) bila executor punya `readfile`/`writefile`; nilai yang tidak dikenal diabaikan dan kembali ke default. Hotkey buka/tutup tidak aktif saat mengetik di TextBox. Menjalankan ulang `hub.lua` menghancurkan hub lama lebih dulu. Map yang tidak didukung menampilkan status `Tidak didukung`, mengunci keempat kartu, dan tidak memuat apa pun.

Semua fitur cheat tetap default OFF; hub hanya menyalakan panel saat tombol `Muat cheat` atau perintah `load` ditekan. Panel VC Bypasser juga default tertutup dan tidak menjalankan bypass sampai `Execute Bypass` diklik. API: `getgenv().__WishubHub` (`toggle`, `open`, `minimize`, `destroy`, `loadCheat`, `unloadCheat`, `setTheme`, `runCommand`, `refresh`, `toggleVC`, `executeVC`, `setVCMuted`, `selectVCVersion`, `version`) dan `getgenv().__WishubHubCleanup()`.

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
- `hub.lua` - WISHUB Hub v1.1.0: UI 5 tab (Home, Cheats, Commands, Music, Settings) yang memanggil `loader.lua` dari repo ini plus panel mengambang `VC BYPASSER` (Bypass V1/V2); konfigurasi di `wishub_hub.cfg`.
- `payloads/hutan.enc`, `payloads/bunker.enc`, `payloads/kampung.enc`, `payloads/cidro.enc` - payload format `WISHUB2` (XTEA-CTR + tag FNV-1a, body base64).
- `docs/hutan.md` - detail panel Hutan.

Tidak ada source plaintext panel di repo ini.
