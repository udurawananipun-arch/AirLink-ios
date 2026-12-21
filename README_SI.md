# AirLink – iOS source starter

මෙය iPhone සහ එකම Wi‑Fi එකේ ඇති laptop browser එක අතර file transfer සඳහා වන iOS source starter එකකි.

## දැනට ඇතුළත් දේ
- iPhone එකේ local HTTP server එකක් start/stop කිරීම
- Laptop browser එකෙන් photo/video/document upload කිරීම
- iPhone වෙත upload කළ files list කිරීම සහ download කිරීම
- PIN එකක් භාවිතයෙන් browser access සීමා කිරීම (starter-level protection)
- QR code වෙනුවට පළමු build එකේ URL එක පෙන්වයි; QR එක පසුව එක් කළ හැක.

## අවශ්‍ය දේ
- Windows PC එකෙන් source files edit කළ හැක.
- IPA compile කිරීමට macOS + Xcode හෝ විශ්වාසදායක cloud macOS build runner එකක් අවශ්‍යයි.
- iPhone එකේ install කිරීමට signing අවශ්‍යයි. eSign භාවිතා කිරීමේදී ඔබට නීත්‍යානුකූලව භාවිත කළ හැකි signing certificate එකක් තිබිය යුතුයි.
- iOS Local Network permission ලබා දිය යුතුයි.
- iPhone සහ laptop එක එකම Wi‑Fi network එකේ තිබිය යුතුයි. Guest Wi‑Fi / client isolation ක්‍රියාත්මක නම් සම්බන්ධ නොවිය හැක.

## Xcode project එකට එක් කිරීම
1. Mac එකක Xcode හි `iOS App` project එකක් `AirLink` නමින් සාදන්න (SwiftUI, Swift).
2. `AirLinkApp.swift` සහ `ContentView.swift` මේ folder එකෙන් project එකට එක් කරන්න.
3. Swift Package Manager හරහා `https://github.com/swisspol/GCDWebServer` package එක එක් කරන්න.
4. Target > Info හි `Privacy - Local Network Usage Description` (`NSLocalNetworkUsageDescription`) = `AirLink uses your local Wi-Fi to transfer files between your iPhone and computer.` ලෙස එක් කරන්න.
5. `Web/index.html` app target එකේ Copy Bundle Resources වෙත එක් කරන්න.
6. Signing & Capabilities හි ඔබගේ Bundle Identifier සහ Team සකස් කරන්න.
7. iPhone එකට run කර Local Network permission Allow කරන්න.

## Windows වලින් IPA build කිරීම
Windows වල Xcode නැති නිසා local Windows build එකකින් iOS IPA compile කළ නොහැක. GitHub Actions macOS runner එකක් හෝ Mac/cloud Mac එකක් භාවිත කළ හැක. Signing certificate/profile සහ Apple account අවශ්‍යතා ඔබගේ distribution ක්‍රමයට අනුව වෙනස් වේ.

## ආරක්ෂාව සහ සීමා
- මෙය පළමු prototype එකකි. Production භාවිතයට පෙර authentication, HTTPS හෝ secure pairing, file size limits, storage quotas, request validation සහ audit logging තවදුරටත් ශක්තිමත් කළ යුතුය.
- Local HTTP නිසා එකම Wi‑Fi network එකේ වෙනත් අයෙකුට traffic නිරීක්ෂණය කළ හැකි අවදානම ඇත. විශ්වාසදායක private Wi‑Fi එකක පමණක් භාවිත කරන්න.
- iOS app එක background එකට ගිය විට server එක නතර විය හැක. පළමු අනුවාදය app එක foreground එකේ තබා භාවිතා කිරීමට සැලසුම් කර ඇත.
- iOS Photos library එකේ සියලුම files ස්වයංක්‍රීයව expose නොකරයි. මෙම prototype එකේ browser එකට upload කරන files app Documents folder එකට ලැබේ. iPhone සිට laptop වෙත export/Photos picker පහසුකම ඊළඟ අදියරේදී එක් කළ යුතුය.
- Screen mirroring ඇතුළත් කර නැත; එය වෙනම ReplayKit Broadcast Extension / WebRTC වැඩකි.
