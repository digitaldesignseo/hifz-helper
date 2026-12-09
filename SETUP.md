# Hifz Helper - chalane ka tareeqa (Step 1-2)

1. Computer par Flutter install karein: https://docs.flutter.dev/get-started/install/windows/mobile
   (Android Studio bhi install hoga). Phir terminal mein `flutter doctor` chala kar sab tick dekh lein.
2. Is zip ko kisi folder mein nikalein.
3. Usi folder mein terminal kholein aur chalayen:
   flutter create --platforms=android .
   flutter pub get
4. Phone ko USB se lagayen (Developer options > USB debugging on), phir:
   flutter run
5. Error aaye to sirf error ki 5-10 lines Claude ko bhejein.

Is version mein kya hai: safha 3 khulta hai (16 lines, asal font), Start/Stop, Ustaad switch,
repeat count, safhe aage peeche. Awaz pehchan abhi nakli hai: Start dabayein, phir kisi bhi
lafz par tap karein = "hafiz ne yeh ayat parhi". Ayat yellow hogi, 3 baar repeat hogi,
phir "Repeat" / "Go to Next" button aayenge.
