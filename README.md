<p align="center"><img src="docs/banner.png" alt="PushToDictate: hold the side mouse button, speak, release; the text is sent to Claude" width="100%"></p>

<p align="center"><b>PushToDictate</b> · push-to-talk for Claude · by Olas GEO · <a href="https://github.com/Olas-GE/PushToDictate/releases/latest"><b>Download</b></a></p>

**Push-to-talk for Claude.** Hold a button, speak, release: your words are sent to Claude.
**Push-to-talk Claude-სთვის**, ანუ ლაპარაკი ღილაკზე დაჭერით, როგორც რაციაში. დააჭირეთ ღილაკს, ილაპარაკეთ, აუშვით და ტექსტი Claude-ს გაეგზავნება.
**Push-to-talk для Claude**: говорите, пока держите кнопку, как в рации. Зажмите кнопку, говорите, отпустите — текст уйдёт в Claude.

Push-to-talk dictation for the **Claude desktop app on Windows**.
Unofficial; not affiliated with or endorsed by Anthropic.

[English](#english) · [ქართული](#ქართული) · [Русский](#русский)

---

## English

### What it does
- **Real push-to-talk, like a walkie-talkie.** Hold the button while you speak and release it when you finish. You don't click to start or stop.
- **Uses Claude's own dictation.** No extra speech engine, account or subscription.
- **Sends the message for you** as soon as the text is in.
- **Works everywhere in the app:** main chat, split windows (chat + thread), several windows, several monitors. The chat under the mouse pointer is used.
- **Finds Claude's buttons by name**, not by screen position, so moving or resizing windows doesn't break it.
- **Checks every step:** that recording really started, that the text arrived and that the message was really sent. If something goes wrong it shows a short notice and never sends anything half-finished.
- Free and open source (MIT).

### Install: 3 steps
1. **Download** `PushToDictate.zip` (**not** "Source code") from [Releases](https://github.com/Olas-GE/PushToDictate/releases/latest) and extract it to any folder, for example `Documents\PushToDictate`.
2. **Run `PushToDictate`** (the file with the blue icon; Windows may hide the `.exe` ending). Windows may show **"Windows protected your PC"**: click **More info → Run anyway**. This appears because the program isn't signed with a paid certificate; the full source code is in this repository.
3. **In the Setup window** choose your button, tick **Start with Windows** and click **OK**.

Requirements: Windows 10 or 11 and the Claude desktop app with dictation available.

**The same with pictures**

1. On the GitHub page open **Releases** (right side), then download **PushToDictate.zip** (not "Source code") and extract it.
<img src="docs/step1-open-releases.png" width="560">

2. Windows may show a blue window. Click **More info**.
<img src="docs/step2-more-info.png" width="360">

3. Then click **Run anyway**.
<img src="docs/step3-run-anyway.png" width="360">

4. In the Setup window choose your button, keep **Start with Windows** ticked and click **OK**.
<img src="docs/step4-setup.png" width="460">

5. The program is running when its blue icon is next to the clock (click the **^** arrow if it's hidden).
<img src="docs/step5-tray.png" width="240">


### Everyday use
1. Point the mouse at the chat you want.
2. **Hold** your button and speak.
3. **Release** it: the text appears and is sent.

A very short tap (under half a second) sends nothing and stops the dictation, so hold the button for as long as you speak. Claude allows only one dictation at a time: if another chat is still recording, PushToDictate tells you and doesn't start a new one.

The tray icon next to the clock (click the **^** arrow if it's hidden) is **blue** when ready and **red** while listening. A small red face symbol with sound waves next to the mouse pointer shows the same while you hold the button, and a thin red frame marks the chat that is listening.

<a id="f13"></a>
### Choosing your button
- **Mouse side buttons Back / Forward (no extra software).** They work only while the mouse is over the Claude window; everywhere else they keep working as Back / Forward.
- **F13 (if your mouse software can assign keys).** Any spare mouse button, working everywhere, without losing Back / Forward:
  - **Logitech G HUB:** select the mouse → **Assignments** → **KEYS** tab → scroll to **F13** → drag it onto the button you want.
  - **Razer Synapse:** select the mouse → click the button → **Keyboard Function** → choose **F13** → **Save**.
  - **Other mouse software:** look for "keyboard function", "keystroke" or "assign key" and choose **F13**. If F13 isn't offered, use a side button instead.
- **A keyboard key.** Tray icon → **Settings**, change `Hotkey=` (for example `F8` or `ScrollLock`), save, then tray icon → **Reload**. It works while the mouse is over Claude or Claude is the active window.

You can change the button at any time: tray icon → **Setup...**

### Tray menu
**Setup...** · **Settings** (the `PushToDictate.ini` file) · **Save button list** · **Open log** · **Start with Windows** · **Check for updates** · **Report a problem** · **Reload** · **Exit**

### Settings (optional)
Tray icon → **Settings** opens the `PushToDictate.ini` file. After changing it, save the file and choose tray icon → **Reload**.
- `Hotkey`: your button (`F13`, `XButton1`, `XButton2` or another key).
- `AutoSend`: `1` sends the message after dictation, `0` only inserts the text and you send it yourself. This also applies when an image or file is attached to the message: with `1`, the dictated text and the attachment are sent together when you release the button.
- `MaxWaitMs`: how long to wait for the transcription, in milliseconds (`15000`).
- `MinHoldMs`: a press shorter than this cancels the dictation and sends nothing, in milliseconds (`500`).
- `Indicator`: `1` shows a small red face symbol next to the mouse pointer while recording, `0` hides it.
- `Frame`: `1` (default) draws a thin red frame around the chat that is listening, `0` hides it.

### If something doesn't work
- **"Dictate button not found"**: Claude has probably updated its interface. Tray icon → **Check for updates**. If there is no new version yet, tray icon → **Save button list** and attach the file to a [new issue](https://github.com/Olas-GE/PushToDictate/issues). The list may contain your chat titles: check it and delete anything private before attaching.
- **The text appears but isn't sent**: transcription took longer than usual. Tray icon → **Settings**, raise `MaxWaitMs` (for example to `25000`), save, **Reload**. If the text stays in the box anyway, PushToDictate clicks Send once more and shows a notice; then press Enter yourself.
- **Nothing happens**: check that the tray icon is there and that only one copy is running. **Open log** shows what happened at the last attempts.
- **"Another chat is still dictating"**: Claude allows only one dictation at a time. Finish or cancel it in the other chat (**Stop dictation**), then try again.
- **"Hold the button while you speak"**: your press was shorter than `MinHoldMs` (half a second by default), so nothing was sent. Hold the button longer, or lower `MinHoldMs`.
- **"No text arrived"**: Claude returned no text, so nothing was sent. If Windows or Claude has only just started, they may not be ready yet: wait a few seconds and try again.
- **"Claude's window is covered or not in front"**: another window is on top of Claude, so PushToDictate skipped the click (it never clicks outside Claude). Bring Claude to the front and try again.
- While Claude is still answering, Claude doesn't allow sending. Your text stays in the box and is sent if Claude finishes in time; otherwise press Enter yourself.

### Privacy
PushToDictate doesn't connect to the internet and collects nothing. It only clicks Claude's own buttons. To know when the transcription is finished it checks how long the text in the message box is; the log keeps only timings, text lengths and the names of the chat's buttons, never your text.

### Uninstall
There is nothing to uninstall: PushToDictate is not installed, it is just a folder. It changes nothing else on your PC (no registry entries, no services, no hidden files). To remove it completely:
1. Tray icon → turn **Start with Windows** off (this removes the one startup shortcut).
2. Tray icon → **Exit**.
3. Delete the folder you extracted. Your settings and log are in that folder, so they go with it.

### Running from source
Install [AutoHotkey v2](https://www.autohotkey.com/), keep `PushToDictate.ahk` and `UIA.ahk` in one folder and run `PushToDictate.ahk`. For changes with Claude, see [CLAUDE.md](CLAUDE.md).

### License and credits
MIT © 2026 Teimuraz Japaridze (Olas GEO). You may use, change and share it freely; keep the copyright notice and my name. Improvements are welcome as pull requests or issues here. The name PushToDictate belongs to the official version in this repository.
Uses [UIA-v2](https://github.com/Descolada/UIA-v2) by Descolada (MIT).
"Claude" is a trademark of Anthropic. This project is independent.

---

## ქართული

### რას აკეთებს
- **ნამდვილი push-to-talk, როგორც რაციაში.** ღილაკს ლაპარაკის დროს იჭერთ და დასრულებისას უშვებთ. დაწყებისა და გაჩერებისთვის დაწკაპუნება არ გჭირდებათ.
- **იყენებს Claude-ის ჩაშენებულ კარნახს.** დამატებითი პროგრამა, ანგარიში ან გამოწერა არ არის საჭირო.
- **შეტყობინებას თავად აგზავნის**, როგორც კი ტექსტი ჩაიწერება.
- **აპის ყველა ფანჯარაში მუშაობს:** ძირითად ჩატში, გაყოფილ ფანჯარაში (ჩატი და thread), რამდენიმე ფანჯარასა და მონიტორზე. ტექსტი იმ ჩატში ჩაიწერება, რომელზეც მაუსი დგას.
- **Claude-ის ღილაკებს სახელით პოულობს** და არა ეკრანზე მდებარეობით, ამიტომ ფანჯრის გადაადგილება ან ზომის შეცვლა მის მუშაობას არ აფერხებს.
- **ყოველ ნაბიჯს ამოწმებს:** ჩაწერა ნამდვილად დაიწყო, ტექსტი მოვიდა და შეტყობინება ნამდვილად გაიგზავნა. თუ რამე ვერ მოხერხდა, მოკლე შეტყობინებას აჩვენებს და დაუმთავრებელს არაფერს აგზავნის.
- უფასოა, კოდი ღიაა (MIT).

### დაყენება სამ ნაბიჯად
1. **ჩამოტვირთეთ** `PushToDictate.zip` (**არა** „Source code“) გვერდიდან [Releases](https://github.com/Olas-GE/PushToDictate/releases/latest) და გახსენით ნებისმიერ საქაღალდეში, მაგალითად `Documents\PushToDictate`.
2. **გაუშვით `PushToDictate`** (ფაილი ლურჯი ხატულით; Windows-ში `.exe` შეიძლება არ ჩანდეს). შეიძლება გამოჩნდეს Windows-ის გაფრთხილება **„Windows protected your PC“**. დააჭირეთ **More info → Run anyway**. გაფრთხილება ჩნდება, ვინაიდან პროგრამა ფასიანი ციფრული სერტიფიკატით არ არის ხელმოწერილი. სრული კოდი ამ რეპოზიტორიაშია.
3. **Setup ფანჯარაში** აირჩიეთ ღილაკი, მონიშნეთ **Start with Windows** და დააჭირეთ **OK**.

მოთხოვნები: Windows 10 ან 11 და Claude-ის desktop აპი, რომელშიც კარნახი ხელმისაწვდომია.

**იგივე სურათებით**

1. GitHub-ის გვერდზე გახსენით **Releases** (მარჯვნივ), ჩამოტვირთეთ **PushToDictate.zip** (არა „Source code“) და ამოარქივეთ.
<img src="docs/step1-open-releases.png" width="560">

2. Windows-მა შეიძლება ლურჯი ფანჯარა აჩვენოს. დააჭირეთ **More info**-ს.
<img src="docs/step2-more-info.png" width="360">

3. მერე დააჭირეთ **Run anyway**-ს.
<img src="docs/step3-run-anyway.png" width="360">

4. Setup ფანჯარაში აირჩიეთ თქვენი ღილაკი, დატოვეთ **Start with Windows** მონიშნული და დააჭირეთ **OK**-ს.
<img src="docs/step4-setup.png" width="460">

5. პროგრამა მუშაობს, როცა მისი ლურჯი ხატულა საათთან ჩანს (თუ არ ჩანს, დააჭირეთ ისარს **^**).
<img src="docs/step5-tray.png" width="240">


### ყოველდღიური გამოყენება
1. მაუსი მიიტანეთ იმ ჩატზე, რომელშიც წერა გსურთ.
2. **დააჭირეთ** ღილაკს, არ აუშვათ და ილაპარაკეთ.
3. **აუშვით** ღილაკი: ტექსტი ჩაიწერება და გაიგზავნება.

ძალიან მოკლე დაჭერა (ნახევარ წამზე ნაკლები) არაფერს აგზავნის და კარნახს აჩერებს, ამიტომ ღილაკს იქამდე ეჭირეთ, სანამ ლაპარაკობთ. Claude ერთდროულად მხოლოდ ერთ კარნახს უშვებს. თუ სხვა ჩატში ჩაწერა ჯერ მიმდინარეობს, პროგრამა ამის შესახებ შეგატყობინებთ და ახალს არ დაიწყებს.

საათის გვერდით ხატულა (თუ არ ჩანს, დააჭირეთ ისარს **^**) **ლურჯია**, როცა პროგრამა მზადაა, და **წითელი**, როცა გისმენთ. ღილაკის დაჭერის დროს ამასვე მაუსის გვერდით პატარა წითელი სახის სიმბოლო ტალღებით აჩვენებს, ხოლო წვრილი წითელი ჩარჩო გიჩვენებთ, რომელი ჩატი გისმენთ.

### ღილაკის არჩევა
- **მაუსის გვერდითი ღილაკები Back / Forward (დამატებითი პროგრამის გარეშე).** მუშაობს მხოლოდ მაშინ, როცა მაუსი Claude-ის ფანჯარაზე დგას. სხვა პროგრამებში ეს ღილაკები ჩვეულებრივ Back / Forward ფუნქციას ინარჩუნებენ.
- **F13 (თუ მაუსის პროგრამა კლავიშის მინიჭების საშუალებას იძლევა).** მაუსის ნებისმიერი თავისუფალი ღილაკი, რომელიც ყველგან მუშაობს და Back / Forward-ს არ იკავებს:
  - **Logitech G HUB:** აირჩიეთ მაუსი → **Assignments** → ჩანართი **KEYS** → ჩამოსქროლეთ **F13**-მდე → გადაათრიეთ სასურველ ღილაკზე.
  - **Razer Synapse:** აირჩიეთ მაუსი → დააჭირეთ ღილაკს → **Keyboard Function** → აირჩიეთ **F13** → **Save**.
  - **სხვა პროგრამა:** მოძებნეთ „keyboard function“, „keystroke“ ან „assign key“ და აირჩიეთ **F13**. თუ F13 სიაში არ არის, გამოიყენეთ გვერდითი ღილაკი.
- **კლავიატურის კლავიში.** ხატულა → **Settings**, შეცვალეთ `Hotkey=` (მაგალითად `F8` ან `ScrollLock`), შეინახეთ, შემდეგ ხატულა → **Reload**. კლავიში მუშაობს, როცა მაუსი Claude-ზე დგას ან Claude აქტიური ფანჯარაა.

ღილაკის შეცვლა ნებისმიერ დროს შეიძლება: ხატულა → **Setup...**

### ხატულის მენიუ
**Setup...** · **Settings** (ფაილი `PushToDictate.ini`) · **Save button list** · **Open log** · **Start with Windows** · **Check for updates** · **Report a problem** · **Reload** · **Exit**

### პარამეტრები (სურვილისამებრ)
ხატულა → **Settings** გახსნის ფაილს `PushToDictate.ini`. ცვლილების შემდეგ შეინახეთ ფაილი და აირჩიეთ ხატულა → **Reload**.
- `Hotkey`: თქვენი ღილაკი (`F13`, `XButton1`, `XButton2` ან სხვა კლავიში).
- `AutoSend`: `1` ნიშნავს, რომ ტექსტი კარნახის შემდეგ იგზავნება. `0` შემთხვევაში ტექსტი მხოლოდ ჩაიწერება და თავად გააგზავნით. ეს ეხება იმ შემთხვევასაც, როცა შეტყობინებას სურათი ან ფაილი აქვს მიმაგრებული: `1` შემთხვევაში ღილაკის აშვებისას ტექსტიც და მიმაგრებული ფაილიც ერთად იგზავნება.
- `MaxWaitMs`: რამდენ ხანს ელოდება ტექსტის ამოცნობას, მილიწამებში (`15000`).
- `MinHoldMs`: ამაზე მოკლე დაჭერა კარნახს აუქმებს და არაფერს აგზავნის, მილიწამებში (`500`).
- `Indicator`: `1` ნიშნავს, რომ ჩაწერისას მაუსის გვერდით პატარა წითელი სახის სიმბოლო ჩნდება, `0` კი მას მალავს.
- `Frame`: `1` (ნაგულისხმევი) ნიშნავს, რომ მოსმენილი ჩატის გარშემო წვრილი წითელი ჩარჩო ჩნდება, `0` კი მას მალავს.

### თუ რამე არ მუშაობს
- **„Dictate button not found“**: Claude-მა, სავარაუდოდ, ინტერფეისი განაახლა. ხატულა → **Check for updates**. თუ ახალი ვერსია ჯერ არ გამოსულა, ხატულა → **Save button list** და ფაილი მიამაგრეთ [ახალ შეტყობინებას](https://github.com/Olas-GE/PushToDictate/issues). სიაში შეიძლება თქვენი ჩატების სათაურები იყოს, ამიტომ მიმაგრებამდე გადახედეთ და პირადი ინფორმაცია წაშალეთ.
- **ტექსტი ჩაიწერა, მაგრამ არ გაიგზავნა**: ტექსტის ამოცნობას ჩვეულებრივზე მეტი დრო დასჭირდა. ხატულა → **Settings**, გაზარდეთ `MaxWaitMs` (მაგალითად `25000`-მდე), შეინახეთ და გააკეთეთ **Reload**. თუ ტექსტი მაინც ველში რჩება, პროგრამა Send-ს კიდევ ერთხელ აჭერს და შეტყობინებას აჩვენებს. ამ შემთხვევაში თავად დააჭირეთ Enter-ს.
- **არაფერი ხდება**: შეამოწმეთ, ჩანს თუ არა ხატულა და ჩართულია თუ არა პროგრამის მხოლოდ ერთი ასლი. **Open log** აჩვენებს, რა მოხდა ბოლო ცდებისას.
- **„Another chat is still dictating“**: Claude ერთდროულად მხოლოდ ერთ კარნახს უშვებს. სხვა ჩატში ჩაწერა დაასრულეთ ან გააუქმეთ (**Stop dictation**) და ხელახლა სცადეთ.
- **„Hold the button while you speak“**: დაჭერა `MinHoldMs`-ზე (ნაგულისხმევად ნახევარი წამი) მოკლე იყო, ამიტომ არაფერი გაიგზავნა. ღილაკს მეტხანს ეჭირეთ ან `MinHoldMs` შეამცირეთ.
- **„No text arrived“**: Claude-მა ტექსტი არ დააბრუნა და არაფერი გაიგზავნა. თუ Windows ან Claude ახლახან ჩაირთო, ისინი ჯერ შეიძლება მზად არ იყოს. დაელოდეთ რამდენიმე წამს და ხელახლა სცადეთ.
- **„Claude's window is covered or not in front“**: Claude-ის ფანჯარა სხვა ფანჯარამ დაფარა, ამიტომ პროგრამამ დაჭერა გამოტოვა (Claude-ს გარეთ ის არასოდეს აჭერს). Claude წინ გამოიტანეთ და ხელახლა სცადეთ.
- სანამ Claude პასუხობს, გაგზავნა შეუძლებელია. თქვენი ტექსტი ველში დარჩება და გაიგზავნება, თუ Claude დროულად დაასრულებს პასუხს. წინააღმდეგ შემთხვევაში დააჭირეთ Enter-ს.

### კონფიდენციალურობა
PushToDictate ინტერნეტს არ უკავშირდება და არანაირ მონაცემს არ აგროვებს. პროგრამა მხოლოდ Claude-ის საკუთარ ღილაკებს აჭერს. ტექსტის ამოცნობის დასრულება რომ განსაზღვროს, ამოწმებს ველში ტექსტის სიგრძეს. ლოგში ინახება მხოლოდ დრო, ტექსტის სიგრძე და ჩატის ღილაკების სახელები. თქვენი ტექსტი ლოგში არ ინახება.

### წაშლა
წასაშლელი არაფერია: PushToDictate არ ინსტალირდება, ეს უბრალოდ საქაღალდეა. ის კომპიუტერში სხვა არაფერს ცვლის (რეესტრში ჩანაწერები, სერვისები და დამალული ფაილები არ ჩნდება). სრულად მოსაშორებლად:
1. ხატულა → გამორთეთ **Start with Windows** (ეს მოხსნის გაშვების ერთადერთ ხაზს).
2. ხატულა → **Exit**.
3. წაშალეთ საქაღალდე, სადაც ამოარქივეთ. პარამეტრები და ლოგი იქვეა, ამიტომ ისინიც მასთან ერთად წაიშლება.

### გაშვება კოდიდან
დააყენეთ [AutoHotkey v2](https://www.autohotkey.com/), `PushToDictate.ahk` და `UIA.ahk` ერთ საქაღალდეში მოათავსეთ და გაუშვით `PushToDictate.ahk`. Claude-ით ცვლილებების შესატანად იხილეთ [CLAUDE.md](CLAUDE.md).

### ლიცენზია
MIT © 2026 Teimuraz Japaridze (Olas GEO). შეგიძლიათ თავისუფლად გამოიყენოთ, შეცვალოთ და გაავრცელოთ, ოღონდ ავტორის სახელი და საავტორო შენიშვნა შეინარჩუნეთ. გაუმჯობესებებს ველით pull request-ის ან issue-ს სახით ამ რეპოზიტორიაში. სახელი PushToDictate ეკუთვნის ამ რეპოზიტორიის ოფიციალურ ვერსიას.
იყენებს ბიბლიოთეკას [UIA-v2](https://github.com/Descolada/UIA-v2) (ავტორი Descolada, MIT).
„Claude“ Anthropic-ის სავაჭრო ნიშანია. ეს პროექტი დამოუკიდებელია.

---

## Русский

### Что делает
- **Настоящий push-to-talk, как в рации.** Держите кнопку, пока говорите, и отпустите, когда закончите. Нажимать для начала и остановки не нужно.
- **Использует встроенную диктовку Claude.** Не нужны другие программы распознавания, аккаунты и подписки.
- **Сам отправляет сообщение**, как только текст появился.
- **Работает во всём приложении:** в основном чате, в разделённом окне (чат и тред), в нескольких окнах и на нескольких мониторах. Текст попадает в тот чат, над которым находится мышь.
- **Находит кнопки Claude по названию**, а не по положению на экране, поэтому перемещение окна или изменение его размера ему не мешают.
- **Проверяет каждый шаг:** началась ли запись, пришёл ли текст, действительно ли сообщение отправлено. Если что-то не получилось, показывает короткое уведомление и не отправляет ничего недоделанного.
- Бесплатно, открытый код (MIT).

### Установка в три шага
1. **Скачайте** `PushToDictate.zip` (**не** «Source code») на странице [Releases](https://github.com/Olas-GE/PushToDictate/releases/latest) и распакуйте в любую папку, например `Documents\PushToDictate`.
2. **Запустите `PushToDictate`** (файл с синим значком; Windows может скрывать окончание `.exe`). Windows может показать **«Windows protected your PC»** («Система Windows защитила ваш компьютер»): нажмите **More info → Run anyway** («Подробнее → Выполнить в любом случае»). Предупреждение появляется потому, что программа не подписана платным сертификатом; весь исходный код находится в этом репозитории.
3. **В окне Setup** выберите кнопку, отметьте **Start with Windows** и нажмите **OK**.

Требования: Windows 10 или 11 и приложение Claude для компьютера с доступной диктовкой.

**То же с картинками**

1. На странице GitHub откройте **Releases** (справа), скачайте **PushToDictate.zip** (не «Source code») и распакуйте.
<img src="docs/step1-open-releases.png" width="560">

2. Windows может показать синее окно. Нажмите **More info**.
<img src="docs/step2-more-info.png" width="360">

3. Затем нажмите **Run anyway**.
<img src="docs/step3-run-anyway.png" width="360">

4. В окне Setup выберите свою кнопку, оставьте галочку **Start with Windows** и нажмите **OK**.
<img src="docs/step4-setup.png" width="460">

5. Программа работает, когда её синий значок виден возле часов (если не видно, нажмите стрелку **^**).
<img src="docs/step5-tray.png" width="240">


### Как пользоваться
1. Наведите мышь на нужный чат.
2. **Нажмите и удерживайте** кнопку, говорите.
3. **Отпустите** кнопку — текст появится и отправится.

Очень короткое нажатие (меньше полсекунды) ничего не отправляет и останавливает диктовку, поэтому держите кнопку, пока говорите. Claude допускает только одну диктовку одновременно: если в другом чате запись ещё идёт, программа сообщит об этом и не начнёт новую.

Значок возле часов (если его не видно, нажмите стрелку **^**) **синий**, когда программа готова, и **красный**, когда слушает. Пока вы держите кнопку, то же самое показывает маленький красный символ лица со звуковыми волнами рядом с указателем мыши, а тонкая красная рамка показывает, какой чат слушает.

### Выбор кнопки
- **Боковые кнопки мыши Back / Forward (без дополнительных программ).** Работают только когда мышь находится над окном Claude; в остальных программах они работают как обычно.
- **F13 (если программа мыши позволяет назначать клавиши).** Любая свободная кнопка мыши, работает везде и не занимает Back / Forward:
  - **Logitech G HUB:** выберите мышь → **Assignments** → вкладка **KEYS** → прокрутите до **F13** → перетащите на нужную кнопку.
  - **Razer Synapse:** выберите мышь → нажмите на кнопку → **Keyboard Function** → выберите **F13** → **Save**.
  - **Другие программы:** найдите «keyboard function», «keystroke» или «assign key» и выберите **F13**. Если F13 в списке нет, используйте боковую кнопку.
- **Клавиша клавиатуры.** Значок → **Settings**, измените `Hotkey=` (например, `F8` или `ScrollLock`), сохраните, затем значок → **Reload**. Клавиша работает, когда мышь над Claude или Claude — активное окно.

Кнопку можно сменить в любой момент: значок → **Setup...**

### Меню значка
**Setup...** · **Settings** (файл `PushToDictate.ini`) · **Save button list** · **Open log** · **Start with Windows** · **Check for updates** · **Report a problem** · **Reload** · **Exit**

### Настройки (по желанию)
Значок → **Settings** открывает файл `PushToDictate.ini`. После изменений сохраните файл и выберите значок → **Reload**.
- `Hotkey`: ваша кнопка (`F13`, `XButton1`, `XButton2` или другая клавиша).
- `AutoSend`: `1` — сообщение отправляется после диктовки, `0` — текст только вставляется, а отправляете вы сами. Это относится и к случаю, когда к сообщению прикреплено изображение или файл: при `1` продиктованный текст и вложение отправляются вместе, когда вы отпускаете кнопку.
- `MaxWaitMs`: сколько ждать распознавания, в миллисекундах (`15000`).
- `MinHoldMs`: нажатие короче этого значения отменяет диктовку и ничего не отправляет, в миллисекундах (`500`).
- `Indicator`: `1` — во время записи рядом с указателем мыши показывается маленький красный символ лица, `0` — скрыт.
- `Frame`: `1` (по умолчанию) — вокруг слушающего чата рисуется тонкая красная рамка, `0` — скрыта.

### Если что-то не работает
- **«Dictate button not found»**: вероятно, Claude обновил интерфейс. Значок → **Check for updates**. Если новой версии ещё нет, значок → **Save button list** и приложите файл к [новому обращению](https://github.com/Olas-GE/PushToDictate/issues). В списке могут быть названия ваших чатов: проверьте его и удалите личное перед отправкой.
- **Текст появился, но не отправился**: распознавание заняло больше времени, чем обычно. Значок → **Settings**, увеличьте `MaxWaitMs` (например, до `25000`), сохраните, **Reload**. Если текст всё равно остался в поле, программа нажмёт Send ещё раз и покажет уведомление; тогда нажмите Enter сами.
- **Ничего не происходит**: проверьте, что значок на месте и запущена только одна копия программы. **Open log** показывает, что произошло при последних попытках.
- **«Another chat is still dictating»**: Claude допускает только одну диктовку одновременно. Завершите или отмените её в другом чате (**Stop dictation**) и повторите.
- **«Hold the button while you speak»**: нажатие было короче `MinHoldMs` (по умолчанию полсекунды), поэтому ничего не отправлено. Держите кнопку дольше или уменьшите `MinHoldMs`.
- **«No text arrived»**: Claude не вернул текст, поэтому ничего не отправлено. Если Windows или Claude только что запустились, они могут быть ещё не готовы. Подождите несколько секунд и повторите.
- **«Claude's window is covered or not in front»**: поверх Claude лежит другое окно, поэтому программа пропустила нажатие (вне Claude она никогда не нажимает). Выведите Claude на передний план и повторите.
- Пока Claude отвечает, отправка невозможна. Ваш текст останется в поле и отправится, если Claude успеет закончить ответ; иначе нажмите Enter сами.

### Конфиденциальность
PushToDictate не подключается к интернету и ничего не собирает. Программа лишь нажимает собственные кнопки Claude. Чтобы понять, что распознавание закончено, она проверяет длину текста в поле ввода; в журнале сохраняются только время, длина текста и названия кнопок чата, но не сам текст.

### Удаление
Удалять нечего: PushToDictate не устанавливается, это просто папка. Больше ничего на компьютере она не меняет (нет записей в реестре, служб и скрытых файлов). Чтобы убрать полностью:
1. Значок → выключите **Start with Windows** (это уберёт единственный ярлык автозапуска).
2. Значок → **Exit**.
3. Удалите папку, в которую распаковали. Настройки и журнал лежат в ней и удалятся вместе с ней.

### Запуск из исходного кода
Установите [AutoHotkey v2](https://www.autohotkey.com/), положите `PushToDictate.ahk` и `UIA.ahk` в одну папку и запустите `PushToDictate.ahk`. Для изменений с помощью Claude см. [CLAUDE.md](CLAUDE.md).

### Лицензия
MIT © 2026 Teimuraz Japaridze (Olas GEO). Можно свободно использовать, менять и распространять, сохранив имя автора и уведомление об авторских правах. Улучшения приветствуются в виде pull request или issue в этом репозитории. Название PushToDictate принадлежит официальной версии из этого репозитория.
Использует библиотеку [UIA-v2](https://github.com/Descolada/UIA-v2) (автор Descolada, MIT).
«Claude» — товарный знак Anthropic. Проект независимый.
