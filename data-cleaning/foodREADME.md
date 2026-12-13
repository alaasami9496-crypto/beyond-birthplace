# Notebooks تنظيف البيانات

## محتويات المشروع
المشروع يحتوي على خمس Jupyter Notebooks، كل Notebook مخصص لملف بيانات خام واحد، بالإضافة إلى هذا الملف.

## تنظيم المجلدات المطلوب

بعد فك ضغط المشروع، ضع ملفات البيانات الخام داخل مجلد اسمه `sources` بهذا الشكل:

```text
project/
├── sources/
│   ├── analytic_data2025_v3.csv
│   ├── SVI_2022_US_county.csv
│   ├── 2025-food-environment-atlas-data.zip
│   ├── PLACES__County_Data__GIS_Friendly_Format___2025_release.csv
│   └── county_outcomes.zip
├── cleaning_notebooks/
│   ├── county_health_rankings.ipynb
│   ├── svi_2022_county.ipynb
│   ├── usda_food_environment_rates.ipynb
│   ├── places_2025_county.ipynb
│   └── opportunity_atlas.ipynb
└── outputs/
```

يمكنك أيضًا وضع ملف المصدر بجوار مجلد الـNotebook؛ الكود يبحث في أكثر من مسار شائع تلقائيًا. عند عدم العثور على الملف ستظهر رسالة واضحة توضح اسم الملف المطلوب والأماكن التي تم البحث فيها بدلًا من خطأ مبهم.

## طريقة التشغيل
1. فك ضغط الملف.
2. أنشئ مجلد `sources` بجوار مجلد `cleaning_notebooks`.
3. ضع ملفات البيانات الخام الخمسة داخله **بنفس أسماء الملفات الموضحة أعلاه**.
4. افتح Jupyter Notebook أو JupyterLab.
5. افتح كل Notebook وشغّل الخلايا بالترتيب من أعلى لأسفل.
6. ستجد ملفات CSV الناتجة في مجلد `outputs` بجوار مجلد الـNotebooks.

## الـNotebooks والملفات الناتجة

| Notebook | ملف CSV الناتج |
|---|---|
| `county_health_rankings.ipynb` | `county_health_rankings.csv` |
| `svi_2022_county.ipynb` | `svi_2022_county.csv` |
| `usda_food_environment_rates.ipynb` | `usda_food_environment_rates.csv` |
| `places_2025_county.ipynb` | `places_2025_county.csv` |
| `opportunity_atlas.ipynb` | `opportunity_atlas.csv` |

## منهجية العمل
- كل Notebook يبدأ بخلية واحدة لاستيراد المكتبات وتجهيز المسارات، ثم خلية واحدة لقراءة المصدر.
- الخلايا التالية مخصصة لفحوصات واضحة ومفيدة: حجم البيانات، عينة من السجلات، أنواع الأعمدة، القيم الناقصة والفارغة، نسب النقص، التكرارات، وصحة الأكواد أو نطاقات المؤشرات حسب طبيعة الملف.
- لا يتم تعويض القيم الناقصة أو حذف الصفوف لمجرد وجود قيم ناقصة.
- لا يتم تعديل ملفات البيانات الخام.
- يتم اختيار الأعمدة المطلوبة أو إنشاء الأعمدة المشتقة المطلوبة فقط، ثم حفظ الناتج في `outputs`.
- ملفات CSV المرجعية أو أي ملفات تنظيف سابقة لا يتم قراءتها أو مقارنتها داخل الـNotebooks.

## المتطلبات
- Python 3
- pandas
- Jupyter Notebook أو JupyterLab

لتثبيت المكتبات عند الحاجة:

```bash
pip install pandas notebook
```

**ملاحظة:** الخلايا مرتبة حسب خطوات العمل وليست مقسمة للوصول إلى عدد محدد. كل خلية كود لها غرض مستقل ومفيد، واستيراد المكتبات مجمّع في خلية واحدة.
