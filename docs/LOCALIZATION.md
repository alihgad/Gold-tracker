# English and Arabic

Enable flutter generate and gen-l10n with template app_en.arb. Match ARB keys, placeholder types and ICU plurals. Use generated delegates, supported locales en and ar. Default to device language when supported, otherwise English. Persist explicit selection immediately. Use directional widgets and isolate mixed-direction numbers and source names. Localize dates in device time. Never store formatted numeric text as canonical values.

## Existing catalog

|Key|English|العربية|
|---|---|---|
|appTitle|Gold Tracker|متابعة الذهب|
|home|Home|الرئيسية|
|portfolio|Portfolio|المحفظة|
|transactions|Transactions|المعاملات|
|analytics|Analytics|التحليلات|
|settings|Settings|الإعدادات|
|buy|Buy gold|شراء ذهب|
|sell|Sell gold|بيع ذهب|
|dealerBuy|Dealer pays you|سعر شراء التاجر منك|
|dealerSell|You pay the dealer|سعر بيع التاجر لك|
|unavailable|Price unavailable|السعر غير متاح|
|stale|Last known price|آخر سعر معروف|
|oversell|Insufficient gold on this date|كمية الذهب غير كافية في هذا التاريخ|
|realized|Realized gain or loss|الربح أو الخسارة المحققة|
|unrealized|Unrealized gain or loss|الربح أو الخسارة غير المحققة|
|empty|No gold recorded yet|لم تسجّل أي ذهب بعد|
|welcome|Track your gold in Egyptian pounds|تابع ذهبك بالجنيه المصري|
|storage|Records stay on this device unless you export them or system backups are enabled. The local database is unencrypted.|تبقى السجلات على هذا الجهاز ما لم تصدّرها أو تفعّل النسخ الاحتياطي للنظام. قاعدة البيانات المحلية غير مشفّرة.|
|language|Language|اللغة|
|name|Name (optional)|الاسم (اختياري)|
|profile|Profile|الملف الشخصي|
|camera|Take photo|التقاط صورة|
|gallery|Choose photo|اختيار صورة|
|removePhoto|Remove photo|إزالة الصورة|
|skip|Skip|تخطّي|
|next|Continue|متابعة|
|save|Save|حفظ|
|cancel|Cancel|إلغاء|
|edit|Edit|تعديل|
|delete|Delete|حذف|
|confirmDelete|Delete this transaction and recalculate balances?|حذف هذه المعاملة وإعادة حساب الأرصدة؟|
|discard|Discard changes?|تجاهل التغييرات؟|
|karat|Karat|العيار|
|weight|Weight (g)|الوزن (جم)|
|available|Available weight|الوزن المتاح|
|perGram|Price per gram|السعر للجرام|
|total|Total (EGP)|الإجمالي (ج.م)|
|paid|Final amount paid including fees|المبلغ المدفوع شامل الرسوم|
|received|Final proceeds|صافي المبلغ المستلم|
|dateTime|Date and time|التاريخ والوقت|
|note|Note (optional)|ملاحظة (اختيارية)|
|preview|Preview|معاينة|
|invalid|Enter a valid positive amount|أدخل قيمة موجبة صحيحة|
|precision|Use up to two decimals for money and three for grams|استخدم منزلتين عشريتين بحد أقصى للمبالغ وثلاثًا للوزن|
|future|Choose a time no later than now|اختر وقتًا لا يتجاوز الوقت الحالي|
|overflow|Value exceeds the supported limit|تتجاوز القيمة الحد المسموح|
|historyConflict|This change would leave too little gold for a later sale.|سيؤدي هذا التغيير إلى عدم كفاية الذهب لعملية بيع لاحقة.|
|cost|Remaining cost|التكلفة المتبقية|
|value|Estimated sale value|قيمة البيع التقديرية|
|average|Average cost per gram|متوسط تكلفة الجرام|
|combined|Total gain or loss|إجمالي الربح أو الخسارة|
|purchases|Lifetime purchases|إجمالي المشتريات|
|proceeds|Lifetime sale proceeds|إجمالي حصيلة البيع|
|allocation|Cost of gold sold|تكلفة الذهب المباع|
|prices|Gold prices|أسعار الذهب|
|source|Source|المصدر|
|dealer|Dealer|التاجر|
|updated|Market update|وقت تحديث السوق|
|fetched|Retrieved|وقت جلب البيانات|
|refresh|Refresh|تحديث|
|fresh|Recent quote|سعر حديث|
|unknown|Update time unknown|وقت التحديث غير معروف|
|indicative|Indicative prices only. Confirm with the dealer. This is not financial advice.|الأسعار استرشادية فقط. تحقّق منها لدى التاجر. هذه ليست نصيحة مالية.|
|offline|Offline. Saved records remain available.|لا يوجد اتصال. السجلات المحفوظة متاحة.|
|rateLimit|Please wait before refreshing again.|يرجى الانتظار قبل التحديث مجددًا.|
|retry|Retry|إعادة المحاولة|
|loading|Loading|جارٍ التحميل|
|failed|Could not complete the operation. Try again.|تعذّر إكمال العملية. حاول مجددًا.|
|noResults|No matching transactions|لا توجد معاملات مطابقة|
|clearFilters|Clear filters|مسح عوامل التصفية|
|all|All|الكل|
|week|7 days|٧ أيام|
|month|30 days|٣٠ يومًا|
|noHistory|History begins when prices are recorded.|يبدأ السجل عند تسجيل الأسعار.|
|theme|Theme|المظهر|
|system|System|النظام|
|light|Light|فاتح|
|dark|Dark|داكن|
|hide|Hide balances|إخفاء الأرصدة|
|show|Show balances|إظهار الأرصدة|
|lock|App lock|قفل التطبيق|
|unlock|Unlock|فتح القفل|
|authenticate|Verify your identity to access your gold records|تحقّق من هويتك للوصول إلى سجلات الذهب|
|credential|Use device credentials|استخدام رمز قفل الجهاز|
|enroll|Set up a screen lock in device settings.|فعّل قفل الشاشة من إعدادات الجهاز.|
|permission|Allow access in device settings.|اسمح بالوصول من إعدادات الجهاز.|
|backup|Backup and restore|النسخ الاحتياطي والاستعادة|
|exportFile|Export encrypted backup|تصدير نسخة احتياطية مشفّرة|
|restore|Restore backup|استعادة نسخة احتياطية|
|password|Passphrase|عبارة المرور|
|repeatPassword|Confirm passphrase|تأكيد عبارة المرور|
|mismatch|Passphrases do not match|عبارتا المرور غير متطابقتين|
|loss|A lost passphrase cannot be recovered.|لا يمكن استرجاع عبارة المرور المفقودة.|
|replace|Replace all local records with this backup?|استبدال جميع السجلات المحلية بهذه النسخة؟|
|badBackup|Incorrect passphrase or damaged backup|عبارة مرور خاطئة أو نسخة تالفة|
|unsupported|Unsupported file version|إصدار الملف غير مدعوم|
|tooLarge|File exceeds the size limit|حجم الملف يتجاوز الحد المسموح|
|done|Done|تم|

## Additional planned copy

These entries are specifications only. Add matching resource keys during the owning feature, including native permission text. Use separate label and formatted value for counts. Use ICU plural forms if a sentence contains a count. Localize platform controls through SDK delegates.

|Key|English|العربية|
|---|---|---|
|invalidTime|Choose a valid local time|اختر وقتًا محليًا صحيحًا|
|changed|Records changed. Review again before saving.|تغيّرت السجلات. راجعها قبل الحفظ.|
|missingRecord|Transaction no longer available|المعاملة لم تعد متاحة|
|storageFailed|Unable to open saved records|تعذّر فتح السجلات المحفوظة|
|saveFailed|Could not save changes|تعذّر حفظ التغييرات|
|diskFull|Free some space and retry|وفّر مساحة ثم أعد المحاولة|
|timeout|Price update timed out|انتهت مهلة تحديث الأسعار|
|cameraUnavailable|Camera unavailable|الكاميرا غير متاحة|
|invalidPhoto|Choose a supported photo within the size limit|اختر صورة مدعومة ضمن الحجم المسموح|
|lockFailed|Could not read the lock settings|تعذّر قراءة إعدادات القفل|
|invalidBackup|Backup contents are invalid|محتوى النسخة الاحتياطية غير صالح|
|restoreFailed|Restore failed. Your earlier records are unchanged.|تعذّرت الاستعادة. لم تتغيّر سجلاتك السابقة.|
|hidden|Hidden|مخفي|
|firstBuy|Record a purchase before selling|سجّل عملية شراء قبل البيع|
|saved|Changes saved|تم حفظ التغييرات|
|gain|Gain|ربح|
|lossAmount|Loss|خسارة|
|noPosition|No holdings|لا توجد حيازات|
|closed|Sold in full|تم البيع بالكامل|
|noRange|No observations in this period|لا توجد أسعار مسجّلة في هذه الفترة|
|transactionCount|Transactions|عدد المعاملات|
|quoteCount|Price observations|عدد الأسعار المسجّلة|
|share|Share encrypted file|مشاركة الملف المشفّر|
|back|Back|رجوع|
|details|Transaction details|تفاصيل المعاملة|
|type|Type|النوع|
|editPhoto|Change photo|تغيير الصورة|
|english|English|الإنجليزية|
|arabic|Arabic|العربية|
|faceReason|Use Face ID to unlock your gold records.|استخدم بصمة الوجه لفتح سجلات الذهب.|
|cameraReason|Use the camera to take your profile photo.|استخدم الكاميرا لالتقاط صورة الملف الشخصي.|
|libraryReason|Select a photo for your profile.|اختر صورة لملفك الشخصي.|
|chartList|View data as a list|عرض البيانات في قائمة|
|status|Price status|حالة السعر|
|priceUnit|EGP per gram|ج.م للجرام|
|currency|EGP|ج.م|
|grams|g|جم|
|amount|Amount|المبلغ|
|changeLanguage|Change language|تغيير اللغة|
|confirm|Confirm|تأكيد|

Use EGP or ج.م and g or جم. Display money with two decimals, grams with up to three, percentages with two. Parse ASCII, Arabic-Indic and Eastern Arabic digits. Trim outer whitespace. Allow one dot or Arabic decimal separator ٫ with digits on both sides if present. Reject grouping, signs, exponent notation and internal whitespace. Test ١٫١٢٥ = 1125 mg and ٦٠٠٠٫٠١ = 600001 piastres. Keep notes and names in their original language.
