# AutumnFamilyCalendar — 家族カレンダー

自宅の Google TV（Chromecast with Google TV）に時計・年月日（曜日）・天気・雨雲レーダー・家族の予定を表示し、
家族それぞれの iPhone（LINE の LIFF、または Safari）から予定を登録する個人用のシステム。ガーデナスの業務とは無関係。

## ローカル作業ディレクトリ

`C:\default\aitakt\family`（2026-12-21 に PC を入れ替えてから。前の PC では `C:\Users\sky_a\AutumnFamliyCarlender`）

- `C:\default` はサーバーの `/htdocs/default` をダウンロードした写し。**このリポジトリのいちばん上 ＝ サーバーの `/htdocs/default/aitakt/family`**（画面の PHP・JS・CSS と `lib/`）。`tv-app/`・`tools/`・`.github/`・`CLAUDE.md`・`deploy*.ps1`・`.gitignore` は手元と GitHub だけにあり、サーバーには置かない
- 2026-12-21 まではリポジトリの中に `family/` フォルダがあり、その外に `tv-app/` などがあった。サーバーの `aitakt` のいちばん上には AiTAKT のシステムが作る紹介ページが置かれるので、家族カレンダーのものはすべて `family` の中に入れた
- `C:\default\aitakt\family` をまるごと FTP で上げない（`deploy.ps1` の合言葉・`.git`・説明書きが公開されてしまう）。サーバーへは必ず `deploy.ps1` で送る
- ここを書き換えてもサーバーには自動で上がらない
- BackYard（`C:\default\Backyard`、別のリポジトリ）と同じ Claude のセッションでまとめて作業する
- ブランチは main だけ。直したら Claude が commit・push・deploy まで行い、送ったファイルを伝える。`git add -A`・`git commit -a` は使わない（ファイルを指定して add）
- `tv-app/familytv-release.p12`・`tv-app/keystore.properties`（アプリの署名の鍵）は 2026-12-21 にオーナーが前の PC からコピーした（サーバーの familytv.apk と同じ鍵なのを確認済み）。なくすと上書き更新できなくなる
- アプリを作る道具: Java 17（`C:\Program Files\Microsoft\jdk-17…`、JAVA_HOME 設定済み）・Android SDK（`C:\Android\Sdk`、platform 35・build-tools 35.0.0・platform-tools）。`tv-app/local.properties`（コミットしない）に `sdk.dir`。作るときは `cmd /c "cd /d C:\default\aitakt\family\tv-app && .\gradlew.bat publishApk"`（PowerShell では `.\gradlew.bat` を直接呼ぶと見つからないことがある）

## 公開 URL

- `https://aitakt.gardenas.net/family/`（サブドメインに空きがないので仮にここ）
- テレビ: `https://aitakt.gardenas.net/family/tv.php?key=…`

## 構成

- いちばん上（サーバーの `family/`） — サーバーに置く PHP 一式（PHP 8 / PDO / MySQL。手元では SQLite でも動く）
  - `index.php` + `app.js` / `app.css` — iPhone 画面（登録フォーム・月表示・メンバー設定）
  - `tv.php` + `tv.js` / `tv.css` — テレビ表示（16:9、vw/vh で大きさを決める）。上の帯＝制作者名（`FAMILY_CREDIT`）と流れるニュース（`FAMILY_NEWS_RSS`、NHK→Yahoo!、10 分キャッシュ、2 日以上止まった RSS は使わない）、左＝日付・大きな時計・天気・雨雲、右＝14 日分の予定（今日・明日は大きく、その先 12 日は 2 列）。色は時間帯で切り替え（朝 5〜10 時 sky・昼 10〜17 時 white・夕方〜夜 warm、23〜5 時は暗く。`?theme=warm` などで固定）
  - テレビは 3 画面（`.views` の `--cur`）: リモコンの ← ＝今月から 3 か月のカレンダー、真ん中＝上の画面、→ ＝年間行事予定（今月から 12 か月。`fam_events.annual`＝「年間行事予定にのせる」の予定と祝日）。2 分さわらなければ真ん中に戻る。`?view=months|year` で固定。リモコンのボタンは WebView が使ってしまうので、アプリの `dispatchKeyEvent` が ↑↓←→・決定・戻るを `window.famKey(name)` に渡し（1.3〜。1.2 は ← → だけ `famNav`）、false が返ったボタンだけアプリが処理（決定＝読み直し、戻る 2 回＝終了）。左右の画面では ↑↓←→ で日・月を選び、`.detail` に省略せずに出す。真ん中は ↓↑ で 14 日から選び、時計の場所に重ねて出す。真ん中で 決定（または ↑）は雨雲レーダーを画面いっぱいにし（`.radarBig`）、↑↓←→ で移動・決定で拡大（6〜11 段、最大の次は 6）・戻るで自宅中心と元の縮尺に戻す（地図の拡大アニメーションは切ってある）。長押しは Chromecast 本体が使うので使えない
  - 「前の日にテレビで知らせる」（`fam_events.remind`）の予定は、15 時からは「明日は …」、10 時までは「今日は …」を日付の下に帯で出す
  - 繰り返し: 毎週（`repeat_days` の曜日、複数可）・毎月 第◯週の曜日（`nthweek`、`repeat_weeks` × `repeat_days`）・毎月（同じ日）・毎年。ICS は BYDAY で書く
  - `api.php` — 読む＝ログインかテレビの鍵、書く＝ログインのみ
  - `ics.php` — iPhone のカレンダー購読用（見るだけ）
  - `lib/family.php` — DB（`fam_members` / `fam_events`、初回に自動作成。あとから足した列は `fam_ensure_columns()` が古いテーブルにも足す）・ログイン・繰り返しの展開・祝日計算・天気・雨雲レーダー
  - `config.php`（コミットする）が `config.local.php`（コミットしない）を読む
- `tv-app/` — Android TV アプリ（Java・外部ライブラリなし。tv.php を全画面 WebView で表示し続ける。開く URL は `app/build.gradle` の `TV_URL`）
  - 自分で更新する: `familytv.json`（`publishApk` が 1 つ上のフォルダに `familytv.apk` と一緒に書く）の versionCode が大きければ聞いて、APK を SHA-256 で確かめて PackageInstaller に渡す（`Updater.java`）
  - 署名の鍵 `tv-app/familytv-release.p12` ＋ `tv-app/keystore.properties` はコミットしない。鍵が変わると上書き更新できない
- LINE: `lib/line.php`・`line_webhook.php`（署名を確かめ、返信で「今日・明日・今週」の予定とボタン）・`liff.php`（LIFF の ID トークンを LINE に確かめ、`fam_line_users` に登録済みならログイン、まだなら家族のパスワードで登録）。プッシュは使っていない（無料の返信だけ）
- テレビのつなぎ方: 鍵なしの tv.php は 6 桁の番号を出す（`fam_pairs`、10 分で失効）→ iPhone の ⚙ で番号を入れる（`pair_approve`）→ テレビに鍵を渡し localStorage に保存。アプリにもリポジトリにも鍵は入れない

## デプロイ

```powershell
cd C:\default\aitakt\family
.\deploy.ps1 -Files "tv.js"                    # 指定したものだけ（1 ファイルずつ並べる）
.\deploy.ps1 -Files "tv.js","lib/family.php"   # 複数
```

- **必ず `-Files` を付ける**（付けないと `config.local.php` を含むサーバーに置くもの全部を送る）
- 送り先は `aitakt/family/…`。`tv-app/`・`tools/`・`.github/`・`.git/`・`*.md`・`*.ps1`・`.gitignore` は `-Files` で指定しても送らない（SKIP と出る）。前の書き方の `family/tv.js` も受け付ける
- `deploy.example.ps1` を `deploy.ps1` にコピーし、BackYard のデプロイ用トークンを入れる（この PC では作成済み）
- BackYard の `api/deploy_receiver.php` が `aitakt/` で始まるパスを aitakt のフォルダへ書き込む

## 注意

- **このリポジトリは公開**。パスワード・鍵・トークン（`config.local.php`、`deploy.ps1`、`tv-app` の署名の鍵）は絶対にコミットしない
- 天気は気象庁の予報 JSON（1 時間キャッシュ）、雨雲は気象庁のタイル（過去 30 分〜1 時間先を 5 分ごと＝降水ナウキャスト `nowc`（1 コマ 0.4 秒）、その先は 1 時間ごとに 6 時間先まで＝降水短時間予報 `rasrf/…/immed/`、15 時間先まで＝降水15時間予報 `rasrf/…/none/`（1 コマ約 1.2 秒）。オーナーの希望は「予想は荒くてもなるべく先まで」。時刻一覧はサーバー経由、画像はブラウザが直接読む。予報は実況より発表が遅れることがあるので、予報自身のいちばん新しい発表時刻で選ぶ）、地図は国土地理院の淡色地図。画面に出典「気象庁・国土地理院」を出す
- 祝日は `fam_holidays()` で計算（2020 年以降の法律。特例の年は対応していない）
