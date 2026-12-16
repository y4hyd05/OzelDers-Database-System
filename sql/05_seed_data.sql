/* =====================================================================
   05_seed_data.sql
   Ornek veriler. Tarihler script'in calistigi gune gore hesaplanir:
   son iki haftada "gecmis" dersler, onumuzdeki iki haftada bos slotlar.

   Gecmis randevular dogrudan INSERT ile degil, PROSEDURLER ile olusturulur
   (@Now parametresiyle zaman geriye alinarak). Boylece cuzdan bakiyeleri,
   komisyonlar, iadeler ve puan ortalamalari gercek akistaki gibi tutarli olur.
   ===================================================================== */
USE OzelDersDB;
GO

SET NOCOUNT ON;

DECLARE @Today DATETIME2(0) = CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2(0));

/* ---------------------------------------------------------------------
   1. Kullanicilar (sp_RegisterUser egitmenler icin Instructors kaydini da acar)
   Tum demo hesaplarin sifresi: Demo1234!
   --------------------------------------------------------------------- */
DECLARE @Pw NVARCHAR(100) = N'Demo1234!';
DECLARE @Admin INT, @Elif INT, @Mert INT, @Zeynep INT, @Can INT,
        @Kerem INT, @Nazli INT, @Baris INT, @Selda INT,
        @Ali INT, @Ayse INT, @Burak INT, @Deniz INT, @Ece INT, @Emre INT;

EXEC dbo.sp_RegisterUser @FirstName = N'Selin', @LastName = N'Aksoy', @Email = N'admin@ozelders.test',
     @Phone = N'05550000000', @UserRole = N'Admin', @Password = @Pw, @UserId = @Admin OUTPUT;

-- Egitmenler
EXEC dbo.sp_RegisterUser @FirstName = N'Elif', @LastName = N'Yılmaz', @Email = N'elif.yilmaz@ozelders.test',
     @Phone = N'05551110001', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 800,
     @Headline = N'8 Yıllık Deneyimli Matematik Eğitmeni', @City = N'İstanbul', @District = N'Beşiktaş',
     @LessonMode = N'Ikisi', @ExperienceYears = 8,
     @Bio = N'Matematik bölümü mezunuyum. Üniversite hazırlık ve üniversite matematiği derslerinde konu anlatımı ile bol soru çözümünü birlikte yürütüyorum.',
     @UserId = @Elif OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Mert', @LastName = N'Kaya', @Email = N'mert.kaya@ozelders.test',
     @Phone = N'05551110002', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 900,
     @Headline = N'Yazılım Mühendisi · Python & Yapay Zeka', @City = N'Ankara', @District = N'Çankaya',
     @LessonMode = N'Online', @ExperienceYears = 6,
     @Bio = N'Sektörde çalışan bir yazılım mühendisiyim. Dersleri küçük projeler üzerinden, kod yazarak işliyoruz.',
     @UserId = @Mert OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Zeynep', @LastName = N'Arslan', @Email = N'zeynep.arslan@ozelders.test',
     @Phone = N'05551110003', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 600,
     @Headline = N'İngilizce Öğretmeni · Konuşma & IELTS', @City = N'İzmir', @District = N'Karşıyaka',
     @LessonMode = N'Ikisi', @ExperienceYears = 5,
     @Bio = N'İngilizce öğretmeniyim. Konuşma pratiği, telaffuz ve IELTS hazırlık derslerinde uzmanım.',
     @UserId = @Zeynep OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Can', @LastName = N'Öztürk', @Email = N'can.ozturk@ozelders.test',
     @Phone = N'05551110004', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 700,
     @Headline = N'Fizik Yüksek Lisans · Soru Çözüm Odaklı', @City = N'Ankara', @District = N'Keçiören',
     @LessonMode = N'YuzYuze', @ExperienceYears = 3,
     @Bio = N'Fizik yüksek lisans öğrencisiyim. Derslerde konuyu kısa tutup soru çözümüne ağırlık veriyorum.',
     @UserId = @Can OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Kerem', @LastName = N'Aydemir', @Email = N'kerem.aydemir@ozelders.test',
     @Phone = N'05551110005', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 750,
     @Headline = N'Kimya Öğretmeni · YKS Hazırlık', @City = N'İzmir', @District = N'Bornova',
     @LessonMode = N'YuzYuze', @ExperienceYears = 12,
     @Bio = N'12 yıldır lise ve YKS kimya dersleri veriyorum. Deney videoları ve özet kartlarla çalışıyoruz.',
     @UserId = @Kerem OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Nazlı', @LastName = N'Erdem', @Email = N'nazli.erdem@ozelders.test',
     @Phone = N'05551110006', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 650,
     @Headline = N'Almanca & İngilizce · Goethe Hazırlık', @City = N'İstanbul', @District = N'Kadıköy',
     @LessonMode = N'Online', @ExperienceYears = 7,
     @Bio = N'Almanya''da yüksek lisans yaptım. A1''den C1''e Almanca ve konuşma odaklı İngilizce dersleri veriyorum.',
     @UserId = @Nazli OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Barış', @LastName = N'Tekin', @Email = N'baris.tekin@ozelders.test',
     @Phone = N'05551110007', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 550,
     @Headline = N'Gitar Eğitmeni · Akustik & Elektro', @City = N'İstanbul', @District = N'Beyoğlu',
     @LessonMode = N'Ikisi', @ExperienceYears = 10,
     @Bio = N'Konservatuvar mezunuyum. Sıfırdan başlayanlara ilk dersten şarkı çaldıran bir yöntemle çalışıyorum.',
     @UserId = @Baris OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Selda', @LastName = N'Uçar', @Email = N'selda.ucar@ozelders.test',
     @Phone = N'05551110008', @UserRole = N'Egitmen', @Password = @Pw, @HourlyRate = 850,
     @Headline = N'Geometri Uzmanı · 15 Yıllık Tecrübe', @City = N'Ankara', @District = N'Çankaya',
     @LessonMode = N'Ikisi', @ExperienceYears = 15,
     @Bio = N'Lise ve sınav hazırlık geometrisinde 15 yıllık deneyim. Görsel çizimlerle kalıcı öğrenme.',
     @UserId = @Selda OUTPUT;

-- Ogrenciler
EXEC dbo.sp_RegisterUser @FirstName = N'Ali',   @LastName = N'Demir',  @Email = N'ali.demir@ozelders.test',   @Phone = N'05552220001', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Ali   OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Ayşe',  @LastName = N'Çelik',  @Email = N'ayse.celik@ozelders.test',  @Phone = N'05552220002', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Ayse  OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Burak', @LastName = N'Şahin',  @Email = N'burak.sahin@ozelders.test', @Phone = N'05552220003', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Burak OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Deniz', @LastName = N'Aydın',  @Email = N'deniz.aydin@ozelders.test', @Phone = N'05552220004', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Deniz OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Ece',   @LastName = N'Koç',    @Email = N'ece.koc@ozelders.test',     @Phone = N'05552220005', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Ece   OUTPUT;
EXEC dbo.sp_RegisterUser @FirstName = N'Emre',  @LastName = N'Yıldız', @Email = N'emre.yildiz@ozelders.test', @Phone = N'05552220006', @UserRole = N'Ogrenci', @Password = @Pw, @UserId = @Emre  OUTPUT;

/* ---------------------------------------------------------------------
   2. Dersler (kategori + varsayilan komisyon)
   --------------------------------------------------------------------- */
INSERT INTO dbo.Subjects (Title, Category, Description, DefaultCommissionRate) VALUES
(N'Kalkülüs',            N'Matematik',       N'Limit, türev, integral ve çok değişkenli analiz',  0.150),
(N'Lineer Cebir',        N'Matematik',       N'Matrisler, vektör uzayları, özdeğerler',           0.150),
(N'Geometri',            N'Matematik',       N'Üçgenler, çember, analitik geometri',              0.150),
(N'Fizik 1',             N'Fen Bilimleri',   N'Mekanik, hareket, enerji ve momentum',             0.150),
(N'Kimya',               N'Fen Bilimleri',   N'Mol kavramı, tepkimeler, organik kimya',           0.150),
(N'Python Programlama',  N'Yazılım',         N'Temel Python, veri yapıları, küçük projeler',      0.120),
(N'Yapay Zekaya Giriş',  N'Yazılım',         N'Makine öğrenmesi, derin öğrenme ve NLP temelleri', 0.120),
(N'C++ Programlama',     N'Yazılım',         N'Nesne yönelimli programlama, bellek yönetimi',     0.120),
(N'İngilizce Konuşma',   N'Yabancı Dil',     N'Konuşma pratiği ve telaffuz',                      0.100),
(N'Almanca',             N'Yabancı Dil',     N'A1-C1 seviyeleri, Goethe sınav hazırlık',          0.100),
(N'Gitar',               N'Müzik',           N'Akustik ve elektro gitar, akor ve ritim',          0.100),
(N'YKS Koçluğu',         N'Eğitim Koçluğu',  N'Çalışma planı, deneme analizi, motivasyon',        0.120);

DECLARE @Kalkulus INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Kalkülüs'),
        @Lineer   INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Lineer Cebir'),
        @Geometri INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Geometri'),
        @Fizik    INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Fizik 1'),
        @Kimya    INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Kimya'),
        @Python   INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Python Programlama'),
        @YZ       INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Yapay Zekaya Giriş'),
        @Cpp      INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'C++ Programlama'),
        @Ingilizce INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'İngilizce Konuşma'),
        @Almanca  INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Almanca'),
        @Gitar    INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Gitar'),
        @Kocluk   INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'YKS Koçluğu');

/* ---------------------------------------------------------------------
   3. Egitmen - ders eslesmeleri (bazilarinda ozel komisyon)
   --------------------------------------------------------------------- */
EXEC dbo.sp_AddInstructorSubject @Elif,   @Kalkulus, 0.120;   -- deneyimli egitmen: %12
EXEC dbo.sp_AddInstructorSubject @Elif,   @Lineer;            -- varsayilan: %15
EXEC dbo.sp_AddInstructorSubject @Elif,   @Kocluk;
EXEC dbo.sp_AddInstructorSubject @Mert,   @Python,   0.100;   -- %10
EXEC dbo.sp_AddInstructorSubject @Mert,   @YZ;
EXEC dbo.sp_AddInstructorSubject @Mert,   @Cpp;
EXEC dbo.sp_AddInstructorSubject @Zeynep, @Ingilizce;
EXEC dbo.sp_AddInstructorSubject @Can,    @Fizik;
EXEC dbo.sp_AddInstructorSubject @Can,    @Kalkulus;
EXEC dbo.sp_AddInstructorSubject @Kerem,  @Kimya,    0.120;
EXEC dbo.sp_AddInstructorSubject @Kerem,  @Kocluk;
EXEC dbo.sp_AddInstructorSubject @Nazli,  @Almanca;
EXEC dbo.sp_AddInstructorSubject @Nazli,  @Ingilizce;
EXEC dbo.sp_AddInstructorSubject @Baris,  @Gitar;
EXEC dbo.sp_AddInstructorSubject @Selda,  @Geometri, 0.120;
EXEC dbo.sp_AddInstructorSubject @Selda,  @Kalkulus;

/* ---------------------------------------------------------------------
   4. Paket sablonlari
   --------------------------------------------------------------------- */
INSERT INTO dbo.PackageTemplates (InstructorId, SubjectId, Title, LessonCount, DiscountRate, ValidDays) VALUES
(@Elif,   @Kalkulus,  N'Kalkülüs 10 Ders Kampı',        10, 0.200, 90),
(@Mert,   @Python,    N'Python Başlangıç Paketi',        5, 0.100, 60),
(@Zeynep, @Ingilizce, N'8 Haftalık Konuşma Kulübü',      8, 0.150, 90),
(@Can,    @Fizik,     N'Fizik 1 Final Hazırlık',         4, 0.100, 30),
(@Nazli,  @Almanca,   N'Almanca A1 Hızlı Başlangıç',     6, 0.120, 60),
(@Selda,  @Geometri,  N'Geometri Sınav Kampı',           8, 0.150, 60);

/* ---------------------------------------------------------------------
   5. Musaitlik slotlari: bugunden 14 gun once ile 14 gun sonrasi arasi
   Set-based INSERT: sayi tablosu (CTE) x egitmen saat sablonu.
   (Gecmis slotlari sp_OpenSlot ile acamayiz, o yuzden dogrudan INSERT;
    cakisma trigger'i yine calisir.)
   --------------------------------------------------------------------- */
;WITH Days AS (
    SELECT TOP (29) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 15 AS DayOffset
    FROM sys.all_objects
),
Pattern AS (   -- egitmen, baslangic saati, sure (dk)
    SELECT * FROM (VALUES
        (@Elif, 10, 60), (@Elif, 14, 60),
        (@Mert, 11, 60), (@Mert, 16, 60),
        (@Zeynep, 9, 60), (@Zeynep, 13, 60), (@Zeynep, 17, 60),
        (@Can, 15, 60), (@Can, 19, 90),
        (@Kerem, 10, 60), (@Kerem, 18, 60),
        (@Nazli, 12, 60), (@Nazli, 20, 60),
        (@Baris, 17, 60),
        (@Selda, 9, 60), (@Selda, 15, 60)
    ) p (InstructorId, StartHour, DurationMin)
)
INSERT INTO dbo.AvailabilitySlots (InstructorId, StartTime, EndTime)
SELECT p.InstructorId,
       DATEADD(HOUR, p.StartHour, DATEADD(DAY, d.DayOffset, @Today)),
       DATEADD(MINUTE, p.DurationMin, DATEADD(HOUR, p.StartHour, DATEADD(DAY, d.DayOffset, @Today)))
FROM Days d
CROSS JOIN Pattern p
WHERE d.DayOffset <> 0;

/* ---------------------------------------------------------------------
   6. Paket satin almalari (20 gun once)
   --------------------------------------------------------------------- */
DECLARE @PkgNow DATETIME2(0) = DATEADD(DAY, -20, @Today), @NewPkg INT,
        @TplKalkulus INT = (SELECT PackageTemplateId FROM dbo.PackageTemplates WHERE Title = N'Kalkülüs 10 Ders Kampı'),
        @TplPython   INT = (SELECT PackageTemplateId FROM dbo.PackageTemplates WHERE Title = N'Python Başlangıç Paketi');

EXEC dbo.sp_PurchasePackage @Ayse,  @TplKalkulus, @PkgNow, @NewPkg OUTPUT;
EXEC dbo.sp_PurchasePackage @Burak, @TplPython,   @PkgNow, @NewPkg OUTPUT;

/* ---------------------------------------------------------------------
   7. Randevu senaryolari
   Her satir: ogrenci, egitmen, ders, gun, saat, paket mi, sonuc, puan, yorum
   Sonuclar: Completed, NoShow, CancelEarly (>24s, %100), CancelMid (2-24s, %75),
             CancelLate (<2s, %50), CancelInstr (egitmen iptali), Future (aktif)
   --------------------------------------------------------------------- */
DECLARE @Plan TABLE (
    PlanNo INT PRIMARY KEY, StudentId INT, InstructorId INT, SubjectId INT,
    DayOffset INT, StartHour INT, UsePackage BIT, Outcome NVARCHAR(20),
    Rating TINYINT NULL, Comment NVARCHAR(500) NULL, AppointmentId INT NULL
);

INSERT INTO @Plan (PlanNo, StudentId, InstructorId, SubjectId, DayOffset, StartHour, UsePackage, Outcome, Rating, Comment) VALUES
( 1, @Ali,   @Elif,   @Kalkulus,  -14, 10, 0, N'Completed',   5, N'Limit konusunu çok iyi anlattı.'),
( 2, @Ayse,  @Elif,   @Kalkulus,  -13, 14, 1, N'Completed',   5, N'Paket çok avantajlı, anlatım harika.'),
( 3, @Ayse,  @Elif,   @Kalkulus,  -11, 14, 1, N'Completed',   4, NULL),
( 4, @Ayse,  @Elif,   @Kalkulus,   -9, 14, 1, N'CancelEarly', NULL, NULL),
( 5, @Burak, @Mert,   @Python,    -12, 11, 1, N'Completed',   5, N'Küçük bir projeyle öğrendik.'),
( 6, @Burak, @Mert,   @Python,    -10, 11, 1, N'NoShow',      NULL, NULL),
( 7, @Deniz, @Mert,   @YZ,         -8, 16, 0, N'Completed',   4, N'Biraz hızlıydı ama faydalı.'),
( 8, @Ece,   @Zeynep, @Ingilizce,  -7,  9, 0, N'Completed',   3, N'Ders geç başladı.'),
( 9, @Emre,  @Zeynep, @Ingilizce,  -6, 13, 0, N'CancelLate',  NULL, NULL),
(10, @Ali,   @Can,    @Fizik,      -5, 15, 0, N'Completed',   5, N'Soruları tek tek çözdük.'),
(11, @Deniz, @Can,    @Kalkulus,   -4, 19, 0, N'CancelMid',   NULL, NULL),
(12, @Ece,   @Elif,   @Lineer,     -3, 10, 0, N'CancelInstr', NULL, NULL),
(13, @Emre,  @Mert,   @Python,     -2, 16, 0, N'Completed',   NULL, NULL),
(14, @Ali,   @Elif,   @Kalkulus,   -2, 14, 0, N'Completed',   4, NULL),
(15, @Ayse,  @Elif,   @Kalkulus,    2, 14, 1, N'Future',      NULL, NULL),
(16, @Burak, @Mert,   @Python,      3, 11, 0, N'Future',      NULL, NULL),
(17, @Deniz, @Zeynep, @Ingilizce,   1,  9, 0, N'Future',      NULL, NULL),
(18, @Ece,   @Can,    @Fizik,       4, 15, 0, N'Future',      NULL, NULL),
(19, @Ali,   @Mert,   @YZ,          5, 16, 0, N'Future',      NULL, NULL),
(20, @Ece,   @Kerem,  @Kimya,     -12, 10, 0, N'Completed',   5, N'Mol kavramını sonunda anladım.'),
(21, @Burak, @Nazli,  @Almanca,    -9, 12, 0, N'Completed',   4, N'Sabırlı ve düzenli bir hoca.'),
(22, @Emre,  @Baris,  @Gitar,      -8, 17, 0, N'Completed',   5, N'İlk dersten akor çalmaya başladım!'),
(23, @Deniz, @Selda,  @Geometri,   -6, 15, 0, N'Completed',   5, N'Sınav öncesi çok iyi geldi, çizimlerle anlatımı harika.'),
(24, @Ayse,  @Selda,  @Geometri,    3,  9, 0, N'Future',      NULL, NULL);

-- CURSOR: plan satirlarini tek tek gezip prosedurleri cagirir
DECLARE @P INT, @S INT, @I INT, @Sub INT, @D INT, @H INT, @UsePkg BIT,
        @Outcome NVARCHAR(20), @Rating TINYINT, @Comment NVARCHAR(500),
        @SlotId INT, @Start DATETIME2(0), @End DATETIME2(0), @Pkg INT,
        @BookNow DATETIME2(0), @ActNow DATETIME2(0), @A INT;

-- sp_CancelAppointment bir sonuc satiri dondurur; seed sirasinda ekrana basilmasin diye yakaliyoruz
DECLARE @CancelResult TABLE (NewStatus NVARCHAR(30), RefundRate DECIMAL(4,3), RefundAmount DECIMAL(10,2),
                             InstructorCompensation DECIMAL(10,2), PlatformCommission DECIMAL(10,2), CreditRestored INT);

DECLARE plan_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT PlanNo, StudentId, InstructorId, SubjectId, DayOffset, StartHour, UsePackage, Outcome, Rating, Comment
    FROM @Plan ORDER BY PlanNo;

OPEN plan_cursor;
FETCH NEXT FROM plan_cursor INTO @P, @S, @I, @Sub, @D, @H, @UsePkg, @Outcome, @Rating, @Comment;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @SlotId = NULL;
    SELECT @SlotId = SlotId, @Start = StartTime, @End = EndTime
    FROM dbo.AvailabilitySlots
    WHERE InstructorId = @I
      AND StartTime = DATEADD(HOUR, @H, DATEADD(DAY, @D, @Today));

    SET @Pkg = NULL;
    IF @UsePkg = 1
        SELECT TOP (1) @Pkg = sp.StudentPackageId
        FROM dbo.StudentPackages sp
        JOIN dbo.PackageTemplates pt ON pt.PackageTemplateId = sp.PackageTemplateId
        WHERE sp.StudentId = @S AND pt.InstructorId = @I AND pt.SubjectId = @Sub;

    -- Gecmis dersler 3 gun once rezerve edilmis gibi; gelecektekiler simdi
    SET @BookNow = CASE WHEN @D < 0 THEN DATEADD(DAY, -3, @Start) ELSE NULL END;

    EXEC dbo.sp_BookAppointment @StudentId = @S, @SlotId = @SlotId, @SubjectId = @Sub,
         @StudentPackageId = @Pkg, @Now = @BookNow, @AppointmentId = @A OUTPUT;

    IF @Outcome = N'Completed'
    BEGIN
        SET @ActNow = DATEADD(HOUR, 1, @End);
        EXEC dbo.sp_CompleteAppointment @A, @I, @ActNow;
    END
    ELSE IF @Outcome = N'NoShow'
    BEGIN
        SET @ActNow = DATEADD(MINUTE, 20, @Start);
        EXEC dbo.sp_ReportNoShow @A, @I, @ActNow;
    END
    ELSE IF @Outcome IN (N'CancelEarly', N'CancelMid', N'CancelLate', N'CancelInstr')
    BEGIN
        SET @ActNow = CASE @Outcome
                          WHEN N'CancelEarly' THEN DATEADD(DAY,    -2, @Start)   -- 48 saat kala
                          WHEN N'CancelMid'   THEN DATEADD(HOUR,   -5, @Start)   -- 5 saat kala
                          WHEN N'CancelLate'  THEN DATEADD(MINUTE, -45, @Start)  -- 45 dk kala
                          ELSE                     DATEADD(HOUR,   -3, @Start)   -- egitmen, 3 saat kala
                      END;
        DECLARE @Canceller INT = CASE WHEN @Outcome = N'CancelInstr' THEN @I ELSE @S END;
        INSERT INTO @CancelResult EXEC dbo.sp_CancelAppointment @A, @Canceller, @ActNow;
    END;

    IF @Rating IS NOT NULL
    BEGIN
        SET @ActNow = DATEADD(HOUR, 2, @End);
        EXEC dbo.sp_AddReview @A, @S, @Rating, @Comment, @ActNow;
    END;

    UPDATE @Plan SET AppointmentId = @A WHERE PlanNo = @P;

    FETCH NEXT FROM plan_cursor INTO @P, @S, @I, @Sub, @D, @H, @UsePkg, @Outcome, @Rating, @Comment;
END;

CLOSE plan_cursor;
DEALLOCATE plan_cursor;

/* ---------------------------------------------------------------------
   8. Ders materyalleri
   --------------------------------------------------------------------- */
DECLARE @A2 INT  = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 2),
        @A5 INT  = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 5),
        @A15 INT = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 15),
        @A16 INT = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 16),
        @A8 INT  = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 8),
        @A9 INT  = (SELECT AppointmentId FROM @Plan WHERE PlanNo = 9),
        @MatNow DATETIME2(0);

SELECT @MatNow = DATEADD(HOUR, -2, StartTime) FROM dbo.vw_AppointmentDetails WHERE AppointmentId = @A2;
EXEC dbo.sp_AddMaterial @A2, @Elif, N'PDF',  N'Limit ve Türev Özeti', N'https://ornek.ozelders.test/materyal/limit-turev.pdf', @MatNow;
EXEC dbo.sp_AddMaterial @A2, @Elif, N'Odev', N'Türev Alıştırmaları (20 soru)', N'https://ornek.ozelders.test/odev/turev-20.pdf', @MatNow;
SELECT @MatNow = DATEADD(HOUR, -2, StartTime) FROM dbo.vw_AppointmentDetails WHERE AppointmentId = @A5;
EXEC dbo.sp_AddMaterial @A5, @Mert, N'Link', N'Ders kodları (GitHub)', N'https://github.com/ornek/python-baslangic', @MatNow;
EXEC dbo.sp_AddMaterial @A15, @Elif, N'PDF', N'İntegral Giriş Notları', N'https://ornek.ozelders.test/materyal/integral-giris.pdf';
EXEC dbo.sp_AddMaterial @A16, @Mert, N'Odev', N'Ön Hazırlık: Listeler ve Döngüler', N'https://ornek.ozelders.test/odev/listeler.pdf';

/* ---------------------------------------------------------------------
   9. Sikayetler (biri cozuldu, biri acik)
   --------------------------------------------------------------------- */
DECLARE @CNow DATETIME2(0), @ComplaintId INT;

SELECT @CNow = DATEADD(HOUR, 3, EndTime) FROM dbo.vw_AppointmentDetails WHERE AppointmentId = @A8;
EXEC dbo.sp_OpenComplaint @A8, @Ece, N'Ders 15 dakika geç başladı, süre telafi edilmedi.', @CNow;
-- Not: SCOPE_IDENTITY() prosedurun icindeki INSERT'i goremez (farkli kapsam),
-- bu yuzden kaydi randevu numarasindan buluyoruz.
SELECT @ComplaintId = ComplaintId FROM dbo.Complaints WHERE AppointmentId = @A8;
SET @CNow = DATEADD(DAY, 1, @CNow);
EXEC dbo.sp_ResolveComplaint @ComplaintId, @Admin, N'Cozuldu', N'Eğitmen uyarıldı, öğrenciye bir sonraki derste 15 dk ek süre verilecek.', @CNow;

SELECT @CNow = DATEADD(HOUR, 1, StartTime) FROM dbo.vw_AppointmentDetails WHERE AppointmentId = @A9;
EXEC dbo.sp_OpenComplaint @A9, @Emre, N'Hastalık nedeniyle son anda iptal ettim, %50 kesinti yerine tam iade talep ediyorum.', @CNow;

/* ---------------------------------------------------------------------
   Ozet
   --------------------------------------------------------------------- */
SELECT 'Users' AS Tablo, COUNT(*) AS Kayit FROM dbo.Users
UNION ALL SELECT 'Instructors',        COUNT(*) FROM dbo.Instructors
UNION ALL SELECT 'Subjects',           COUNT(*) FROM dbo.Subjects
UNION ALL SELECT 'InstructorSubjects', COUNT(*) FROM dbo.InstructorSubjects
UNION ALL SELECT 'AvailabilitySlots',  COUNT(*) FROM dbo.AvailabilitySlots
UNION ALL SELECT 'PackageTemplates',   COUNT(*) FROM dbo.PackageTemplates
UNION ALL SELECT 'StudentPackages',    COUNT(*) FROM dbo.StudentPackages
UNION ALL SELECT 'Appointments',       COUNT(*) FROM dbo.Appointments
UNION ALL SELECT 'Payments',           COUNT(*) FROM dbo.Payments
UNION ALL SELECT 'Reviews',            COUNT(*) FROM dbo.Reviews
UNION ALL SELECT 'LessonMaterials',    COUNT(*) FROM dbo.LessonMaterials
UNION ALL SELECT 'Complaints',         COUNT(*) FROM dbo.Complaints;
GO
