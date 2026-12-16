# 🎓 ETT · Özel Ders Rezervasyon Sistemi (OzelDersDB)

Öğrencilerin eğitmen arayıp ders saati rezerve ettiği, ödemenin **emanet (escrow)** usulüyle platformda beklediği, ders paketi / iptal-iade / devamsızlık / yorum süreçlerini yöneten bir veritabanı projesi.

- **Veritabanı:** Microsoft SQL Server (T-SQL), 12 tablo
- **Arayüz:** Python + Streamlit (pyodbc ile bağlanır)
- **İlke:** Tüm iş kuralları veritabanındadır (kısıtlar, trigger'lar, stored procedure'ler). Arayüz yalnızca view'ları okur ve prosedürleri çağırır.

## Kurulum

Gerekenler: SQL Server (Express yeterli), ODBC Driver 18 for SQL Server, Python 3.10+.

```powershell
# 1. Veritabanını sıfırdan kur (00-06 arası script'ler)
.\run_sql.ps1

# 2. Python ortamı
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt

# 3. Arayüzü başlat -> http://localhost:8501
.\.venv\Scripts\python.exe -m streamlit run app\app.py
```

Sunucu adı varsayılan olarak `localhost\SQLEXPRESS`'tir (Windows kimlik doğrulaması). Farklıysa `$env:OZELDERS_SERVER = "SUNUCU\ADI"` ayarlayın. Script'ler SSMS'te sırayla açılıp çalıştırılarak da kurulabilir.

## Arayüz

- **İki koyu tema:** Açılışta kullanıcı **DUNE** (çöl, baharat turuncusu) ya da **DOOMSDAY** (yeşil enerji portalı, metal) arayüzünü seçer; üst menüdeki 🎨 ile değiştirilebilir. Temalar filmlerden esinlenmiş hayran tasarımıdır, resmi logo veya görsel kullanılmaz; tüm görseller elle çizilmiş SVG'dir.
- **Site sayfaları:** Ana sayfa (ders + yer arama, kategoriler, öne çıkan eğitmenler, nasıl çalışır, yorumlar, SSS), eğitmen arama (filtreler), eğitmen profili (rezervasyon kutusu, paketler, yorumlar).
- **Giriş ekranları:** Üye (öğrenci), eğitmen ve admin girişi ayrı sekmelerdedir; öğrenci veya eğitmen olarak üye olunabilir. Şifreler veritabanında salt + SHA2-256 özeti olarak saklanır (`sp_Login`).
- **Paneller:** Öğrenci (randevular, iptal/iade, yorum, materyal, paketler), eğitmen (dersi tamamla, devamsızlık, slot aç, profil düzenle, cüzdan), admin (ciro/komisyon grafikleri, şikayetler, kullanıcılar).
- **⏱ Demo saati:** Zamana bağlı kuralları (iptal kademeleri, ders tamamlama) sunumda beklemeden göstermek için sistem saatini simüle eder.

**Demo hesapları** (hepsinin şifresi `Demo1234!`): öğrenci `ali.demir@ozelders.test`, eğitmen `elif.yilmaz@ozelders.test`, admin `admin@ozelders.test`.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `sql/00_create_database.sql` | Veritabanını siler ve yeniden oluşturur |
| `sql/01_tables.sql` | 12 tablo, PK/FK/CHECK/UNIQUE/DEFAULT kısıtları, indeksler |
| `sql/02_functions_views.sql` | 3 fonksiyon, 7 view |
| `sql/03_triggers.sql` | 3 trigger (slot çakışması, öğrenci çakışması, puan ortalaması) |
| `sql/04_procedures.sql` | 14 stored procedure (kayıt, giriş, rezervasyon, iptal, tamamlama, paket…) |
| `sql/05_seed_data.sql` | Örnek veri: 15 kullanıcı (8 eğitmen), 12 ders, 448 slot, 24 randevu senaryosu |
| `sql/06_report_queries.sql` | 16 rapor sorgusu (JOIN, GROUP BY/HAVING, CTE, RANK, SUM OVER) |
| `sql/07_tests.sql` | İş kuralı testleri: 10 kural ihlali + iade tablosu + başarılı akış (veriyi değiştirir) |
| `app/` | Streamlit arayüzü: tema seçimi, site sayfaları, giriş/kayıt, rol panelleri |
| `run_sql.ps1` | SQL dosyalarını sırayla çalıştıran yardımcı |
| `docs/ETT_Proje_Raporu.docx` | Proje raporu (Word) |

## Veri modeli

```mermaid
erDiagram
    Users ||--o| Instructors : "eğitmen ise"
    Instructors ||--o{ InstructorSubjects : verir
    Subjects ||--o{ InstructorSubjects : verilir
    InstructorSubjects ||--o{ PackageTemplates : paketi
    Instructors ||--o{ AvailabilitySlots : açar
    PackageTemplates ||--o{ StudentPackages : "satın alınır"
    Users ||--o{ StudentPackages : "öğrenci alır"
    AvailabilitySlots ||--o{ Appointments : "rezerve edilir"
    Users ||--o{ Appointments : öğrenci
    Subjects ||--o{ Appointments : konu
    StudentPackages |o--o{ Appointments : krediyle
    Appointments ||--|| Payments : ödeme
    Appointments ||--o| Reviews : yorum
    Appointments ||--o{ LessonMaterials : materyal
    Appointments ||--o{ Complaints : şikayet
    Users ||--o{ Complaints : "açar / çözer"
```

## İş kuralları ve nerede uygulandıkları

| Kural | Uygulama |
|---|---|
| Rolü öğrenci olan biri eğitmen tablosuna giremez, sadece öğrenciler randevu alabilir | Hesaplanmış `UserRole` kolonu + bileşik FK `(UserId, UserRole)` |
| Bir eğitmen birden fazla ders, bir ders birden fazla eğitmen | `InstructorSubjects` köprü tablosu |
| Eğitmen aynı saate iki slot açamaz (kısmi çakışma dahil) | `trg_Slots_NoOverlap` |
| Öğrenci aynı saatte iki hocadan randevu alamaz | `trg_Appointments_StudentNoOverlap` |
| Bir slotta tek aktif randevu; iptal edilen slot tekrar satılır | Filtreli unique index `UX_Appointments_ActiveSlot` |
| Para önce havuzda (escrow), ders bitince eğitmenin cüzdanına | `sp_BookAppointment` → `In_Escrow`, `sp_CompleteAppointment` → `Released` |
| Komisyon %10–15, derse göre varsayılan + eğitmen-ders özel oranı | `fn_GetCommissionRate`, CHECK kısıtları, oran ödemeye kopyalanır |
| Paket fiyatı = ders sayısı × saatlik ücret × (1 − indirim) | `fn_PackagePrice`, `sp_PurchasePackage` |
| Paketli derste karttan çekim yok, kalan hak 1 azalır | `sp_BookAppointment` |
| Öğrenci iptali: ≥24 saat %100, 2–24 saat %75, <2 saat %50 iade; kalan kısım eğitmene telafi | `fn_StudentRefundRate`, `sp_CancelAppointment` |
| Eğitmen iptali: %100 iade, komisyon yok | `sp_CancelAppointment` |
| Devamsızlık: iade yok, ücret eğitmene geçer | `sp_ReportNoShow` |
| Sadece tamamlanan derse, bir kez yorum; puan ortalaması otomatik | `sp_AddReview`, `trg_Reviews_UpdateRating` |
| Para dengesi: Brüt = İade + Komisyon + Eğitmene net | `CK_Payments_Split` |

## Tasarım kararları (spec'te açık bırakılan noktalar)

1. **2–24 saat arası iptal:** %75 iade; iade oranı kesintisiz azalır.
2. **Komisyon:** Her dersin varsayılan oranı var, eğitmen-ders çifti için özel oran tanımlanabilir (NULL = varsayılan).
3. **Paket:** Bir eğitmen + ders çiftine bağlıdır, yalnızca 60 dakikalık derslerde kullanılır. Tam iadede ders hakkı geri yüklenir; kısmi iadede hak kullanılmış sayılır ve iade tutarı öğrenciye para olarak döner.
4. **Materyal:** Slota değil randevuya bağlıdır, çünkü iptal edilen slot başka öğrenciye satılabilir.
5. **Zaman simülasyonu:** Prosedürlerin `@Now` parametresi ve arayüzdeki "Demo saati" ile zamana bağlı kurallar beklemeden gösterilebilir.
