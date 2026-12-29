<div dir="rtl" align="right">

<p align="center">
  <img src="assets/demo-v2.gif" alt="Buds Bar" width="100%" />
</p>

<h1 align="center">Buds Bar</h1>

<p align="center">
  کنترلر بومی و متن‌باز هدفون‌های Samsung Galaxy Buds در منوبار macOS.
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="#ویژگی‌ها">ویژگی‌ها</a> · <a href="#ساخت-و-اجرا">ساخت و اجرا</a>
</p>

---

## قابلیت Push to Hear (حالت صحبت)

بدون درآوردن ایرباد یا دست زدن به اسلایدر صدا، سریع صحبت کنید:

| ژست | عملکرد |
| :--- | :--- |
| **نگه‌داشتن `Right ⌥`** *(>120ms)* | هدفون می‌رود روی **Ambient** و صدای مک روی **۱۸٪** (یا **Mute**) می‌رود همراه با HUD شناور. با رها کردن، ANC و صدا برمی‌گردند. |
| **سه‌بار تپ `Right ⌥`** | حالت صحبت را **قفل** می‌کند (بدون نیاز به نگه‌داشتن کلید، صدای مک ۱۸٪). |
| **یک تپ `⌥`** *(وقتی قفل است)* | قفل را باز می‌کند و حالت قبلی ANC و صدا را برمی‌گرداند. |

## ویژگی‌ها

- **کنترل نویز:** سوئیچ سریع بین **Off**، **ANC** و **Ambient**.
- **سطح حذف نویز:** تغییر بین **Low** و **High**.
- **اکولایزر:** `Normal`، `Bass`، `Soft`، `Dynamic`، `Clear` و `Treble`.
- **قابلیت‌های هوشمند:** روشن/خاموش کردن **Voice Detect** و **Lock Touchpad**.
- **پریست‌های سریع:** حالت‌های **Focus**، **Cinema** و **Night**.
- **شناسایی خودکار:** به‌صورت خودکار هر Galaxy Buds متصل به مک را پیدا می‌کند (بدون نیاز به آدرس MAC ثابت).
- **کاملاً آفلاین و سبک:** نوشته‌شده با `Swift`، `SwiftUI` و `IOBluetooth` روی پروتکل محلی Bluetooth SPP/RFCOMM بدون هیچ وابستگی خارجی.

## ساخت و اجرا

```bash
git clone https://github.com/parhamkm/buds-bar.git
cd buds-bar
chmod +x build.sh
./build.sh
open "build/Buds Bar.app"
```

هدفون را از **System Settings → Bluetooth** به مک وصل کنید و روی آیکون ایرباد در منوبار بزنید.

## مجوز

منتشر شده تحت مجوز [MIT](LICENSE).

</div>
