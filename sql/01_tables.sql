/* =====================================================================
   01_tables.sql
   12 tablo: anahtarlar, CHECK / UNIQUE / DEFAULT kisitlari ve indeksler.

   Kisit isimlendirme kurali (hata mesajlarini okunur yapar):
     PK_<Tablo>   Primary Key        FK_<Tablo>_<Hedef>  Foreign Key
     UQ_<Tablo>_  Unique             CK_<Tablo>_<Kural>  Check
     DF_<Tablo>_  Default            IX_ / UX_           (Unique) Index
   ===================================================================== */
USE OzelDersDB;
GO

/* =====================================================================
   1. USERS - Kullanicilar (ogrenci, egitmen, admin tek tabloda)
   ===================================================================== */
CREATE TABLE dbo.Users (
    UserId     INT IDENTITY(1,1) NOT NULL,
    FirstName  NVARCHAR(100)     NOT NULL,
    LastName   NVARCHAR(100)     NOT NULL,
    Email      NVARCHAR(200)     NOT NULL,
    Phone      NVARCHAR(20)      NULL,
    UserRole   NVARCHAR(20)      NOT NULL,
    -- Sifre ACIK METIN olarak saklanmaz: rastgele "salt" + SHA2-256 ozeti.
    -- Ayni sifreye sahip iki kullanicinin ozeti bile farkli olur.
    PasswordHash VARBINARY(32)   NOT NULL,
    PasswordSalt VARBINARY(16)   NOT NULL,
    IsActive   BIT               NOT NULL CONSTRAINT DF_Users_IsActive  DEFAULT 1,
    CreatedAt  DATETIME2(0)      NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Users        PRIMARY KEY (UserId),
    CONSTRAINT UQ_Users_Email  UNIQUE (Email),
    CONSTRAINT CK_Users_Role   CHECK (UserRole IN (N'Admin', N'Egitmen', N'Ogrenci')),
    CONSTRAINT CK_Users_Email  CHECK (Email LIKE N'%_@_%._%'),
    -- (UserId, UserRole) cifti de benzersiz: diger tablolar bu cifte FK kurarak
    -- "bu kisi gercekten egitmen / ogrenci mi?" kuralini zorlar.
    CONSTRAINT UQ_Users_IdRole UNIQUE (UserId, UserRole)
);
GO

/* =====================================================================
   2. INSTRUCTORS - Egitmen detaylari (Users ile 1-1)
   UserRole: her zaman 'Egitmen' olan PERSISTED hesaplanmis kolon.
   FK (InstructorId, UserRole) -> Users(UserId, UserRole) sayesinde rolu
   'Ogrenci' olan biri bu tabloya EKLENEMEZ.
   ===================================================================== */
CREATE TABLE dbo.Instructors (
    InstructorId   INT            NOT NULL,
    UserRole       AS CAST(N'Egitmen' AS NVARCHAR(20)) PERSISTED,
    Headline       NVARCHAR(150)  NULL,     -- profil basligi: "8 Yillik Deneyimli Matematik Egitmeni"
    Bio            NVARCHAR(1000) NULL,
    City           NVARCHAR(50)   NULL,
    District       NVARCHAR(50)   NULL,
    LessonMode     NVARCHAR(10)   NOT NULL CONSTRAINT DF_Instructors_Mode DEFAULT N'Ikisi',
    ExperienceYears TINYINT       NULL,
    HourlyRate     DECIMAL(10,2)  NOT NULL,
    WalletBalance  DECIMAL(12,2)  NOT NULL CONSTRAINT DF_Instructors_Wallet  DEFAULT 0,
    RatingAvg      DECIMAL(3,2)   NOT NULL CONSTRAINT DF_Instructors_Rating  DEFAULT 0,
    TotalReviews   INT            NOT NULL CONSTRAINT DF_Instructors_Reviews DEFAULT 0,

    CONSTRAINT PK_Instructors       PRIMARY KEY (InstructorId),
    CONSTRAINT FK_Instructors_Users FOREIGN KEY (InstructorId, UserRole)
        REFERENCES dbo.Users (UserId, UserRole),
    CONSTRAINT CK_Instructors_Mode    CHECK (LessonMode IN (N'Online', N'YuzYuze', N'Ikisi')),
    CONSTRAINT CK_Instructors_Rate    CHECK (HourlyRate > 0),
    CONSTRAINT CK_Instructors_Wallet  CHECK (WalletBalance >= 0),
    CONSTRAINT CK_Instructors_Rating  CHECK (RatingAvg BETWEEN 0 AND 5),
    CONSTRAINT CK_Instructors_Reviews CHECK (TotalReviews >= 0)
);
GO

/* =====================================================================
   3. SUBJECTS - Dersler / konular
   DefaultCommissionRate: bu dersin varsayilan platform komisyonu (%10-%15).
   ===================================================================== */
CREATE TABLE dbo.Subjects (
    SubjectId              INT IDENTITY(1,1) NOT NULL,
    Title                  NVARCHAR(200)     NOT NULL,
    Category               NVARCHAR(100)     NOT NULL,
    Description            NVARCHAR(500)     NULL,
    DefaultCommissionRate  DECIMAL(4,3)      NOT NULL CONSTRAINT DF_Subjects_Commission DEFAULT 0.150,

    CONSTRAINT PK_Subjects            PRIMARY KEY (SubjectId),
    CONSTRAINT UQ_Subjects_Title      UNIQUE (Title),
    CONSTRAINT CK_Subjects_Commission CHECK (DefaultCommissionRate BETWEEN 0.100 AND 0.150)
);
GO

/* =====================================================================
   4. INSTRUCTOR_SUBJECTS - Egitmen <-> Ders (cok-a-cok kopru tablo)
   CommissionRate: bu egitmen-ders ciftine OZEL komisyon.
   NULL ise dersin varsayilan orani kullanilir (fn_GetCommissionRate).
   ===================================================================== */
CREATE TABLE dbo.InstructorSubjects (
    InstructorId    INT          NOT NULL,
    SubjectId       INT          NOT NULL,
    CommissionRate  DECIMAL(4,3) NULL,

    CONSTRAINT PK_InstructorSubjects PRIMARY KEY (InstructorId, SubjectId),
    CONSTRAINT FK_InstructorSubjects_Instructors FOREIGN KEY (InstructorId)
        REFERENCES dbo.Instructors (InstructorId),
    CONSTRAINT FK_InstructorSubjects_Subjects FOREIGN KEY (SubjectId)
        REFERENCES dbo.Subjects (SubjectId),
    CONSTRAINT CK_InstructorSubjects_Commission
        CHECK (CommissionRate IS NULL OR CommissionRate BETWEEN 0.100 AND 0.150)
);
GO

/* =====================================================================
   5. AVAILABILITY_SLOTS - Egitmenin actigi musait zaman dilimleri
   Ayni egitmenin slotlarinin CAKISMAMASI trigger ile kontrol edilir
   (03_triggers.sql -> trg_Slots_NoOverlap).
   ===================================================================== */
CREATE TABLE dbo.AvailabilitySlots (
    SlotId        INT IDENTITY(1,1) NOT NULL,
    InstructorId  INT               NOT NULL,
    StartTime     DATETIME2(0)      NOT NULL,
    EndTime       DATETIME2(0)      NOT NULL,
    IsBooked      BIT               NOT NULL CONSTRAINT DF_Slots_IsBooked DEFAULT 0,

    CONSTRAINT PK_AvailabilitySlots PRIMARY KEY (SlotId),
    CONSTRAINT FK_Slots_Instructors FOREIGN KEY (InstructorId)
        REFERENCES dbo.Instructors (InstructorId),
    CONSTRAINT CK_Slots_Time     CHECK (EndTime > StartTime),
    -- Ders suresi 30 dk ile 3 saat arasinda ve 30 dakikanin kati olmali
    CONSTRAINT CK_Slots_Duration CHECK (DATEDIFF(MINUTE, StartTime, EndTime) BETWEEN 30 AND 180
                                        AND DATEDIFF(MINUTE, StartTime, EndTime) % 30 = 0)
);
GO

CREATE INDEX IX_Slots_Instructor_Start ON dbo.AvailabilitySlots (InstructorId, StartTime);
GO

/* =====================================================================
   6. PACKAGE_TEMPLATES - Paket sablonlari ("Kalkulus 10 ders kampi")
   Paket bir egitmen-ders ciftine baglidir (FK -> InstructorSubjects).
   Fiyat satin alma aninda hesaplanir:
       DersSayisi * SaatlikUcret * (1 - IndirimOrani)
   ===================================================================== */
CREATE TABLE dbo.PackageTemplates (
    PackageTemplateId  INT IDENTITY(1,1) NOT NULL,
    InstructorId       INT               NOT NULL,
    SubjectId          INT               NOT NULL,
    Title              NVARCHAR(200)     NOT NULL,
    LessonCount        INT               NOT NULL,
    DiscountRate       DECIMAL(4,3)      NOT NULL,
    ValidDays          INT               NOT NULL CONSTRAINT DF_PackageTemplates_ValidDays DEFAULT 90,
    IsActive           BIT               NOT NULL CONSTRAINT DF_PackageTemplates_IsActive  DEFAULT 1,

    CONSTRAINT PK_PackageTemplates PRIMARY KEY (PackageTemplateId),
    CONSTRAINT FK_PackageTemplates_InstructorSubjects FOREIGN KEY (InstructorId, SubjectId)
        REFERENCES dbo.InstructorSubjects (InstructorId, SubjectId),
    CONSTRAINT CK_PackageTemplates_Lessons   CHECK (LessonCount BETWEEN 2 AND 50),
    CONSTRAINT CK_PackageTemplates_Discount  CHECK (DiscountRate BETWEEN 0 AND 0.500),
    CONSTRAINT CK_PackageTemplates_ValidDays CHECK (ValidDays BETWEEN 7 AND 365)
);
GO

/* =====================================================================
   7. STUDENT_PACKAGES - Ogrencinin satin aldigi paketler / kalan ders hakki
   UnitPrice: 1 dersin degeri (PricePaid / TotalLessons). Paketle alinan
   her randevunun odemesi bu tutar uzerinden hesaplanir.
   ===================================================================== */
CREATE TABLE dbo.StudentPackages (
    StudentPackageId   INT IDENTITY(1,1) NOT NULL,
    StudentId          INT               NOT NULL,
    StudentRole        AS CAST(N'Ogrenci' AS NVARCHAR(20)) PERSISTED,
    PackageTemplateId  INT               NOT NULL,
    TotalLessons       INT               NOT NULL,
    RemainingLessons   INT               NOT NULL,
    PricePaid          DECIMAL(10,2)     NOT NULL,
    UnitPrice          DECIMAL(10,2)     NOT NULL,
    PurchasedAt        DATETIME2(0)      NOT NULL,
    ExpiresAt          DATETIME2(0)      NOT NULL,

    CONSTRAINT PK_StudentPackages PRIMARY KEY (StudentPackageId),
    CONSTRAINT FK_StudentPackages_Student FOREIGN KEY (StudentId, StudentRole)
        REFERENCES dbo.Users (UserId, UserRole),
    CONSTRAINT FK_StudentPackages_Templates FOREIGN KEY (PackageTemplateId)
        REFERENCES dbo.PackageTemplates (PackageTemplateId),
    CONSTRAINT CK_StudentPackages_Remaining CHECK (RemainingLessons BETWEEN 0 AND TotalLessons),
    CONSTRAINT CK_StudentPackages_Price     CHECK (PricePaid > 0 AND UnitPrice > 0),
    CONSTRAINT CK_StudentPackages_Dates     CHECK (ExpiresAt > PurchasedAt)
);
GO

CREATE INDEX IX_StudentPackages_Student ON dbo.StudentPackages (StudentId);
GO

/* =====================================================================
   8. APPOINTMENTS - Randevular (ogrenci + slot + ders bulusmasi)
   - Egitmen slot uzerinden gelir; ayrica tutulmaz (tutarsizlik olmasin).
   - StudentRole + FK: sadece ogrenciler randevu alabilir.
   - StudentPackageId doluysa ders paket kredisiyle alinmistir.
   Durumlar:
     Confirmed            -> onaylandi, para escrow'da
     Completed            -> ders yapildi, para egitmene gecti
     NoShow               -> ogrenci gelmedi, para egitmene gecti
     Cancelled_Student    -> ogrenci iptal etti (kademeli iade)
     Cancelled_Instructor -> egitmen iptal etti (%100 iade)
   ===================================================================== */
CREATE TABLE dbo.Appointments (
    AppointmentId     INT IDENTITY(1,1) NOT NULL,
    SlotId            INT               NOT NULL,
    StudentId         INT               NOT NULL,
    StudentRole       AS CAST(N'Ogrenci' AS NVARCHAR(20)) PERSISTED,
    SubjectId         INT               NOT NULL,
    StudentPackageId  INT               NULL,
    Status            NVARCHAR(30)      NOT NULL CONSTRAINT DF_Appointments_Status DEFAULT N'Confirmed',
    CreatedAt         DATETIME2(0)      NOT NULL CONSTRAINT DF_Appointments_CreatedAt DEFAULT SYSDATETIME(),
    ClosedAt          DATETIME2(0)      NULL,   -- tamamlanma / iptal / devamsizlik zamani

    CONSTRAINT PK_Appointments PRIMARY KEY (AppointmentId),
    CONSTRAINT FK_Appointments_Slots    FOREIGN KEY (SlotId)
        REFERENCES dbo.AvailabilitySlots (SlotId),
    CONSTRAINT FK_Appointments_Student  FOREIGN KEY (StudentId, StudentRole)
        REFERENCES dbo.Users (UserId, UserRole),
    CONSTRAINT FK_Appointments_Subjects FOREIGN KEY (SubjectId)
        REFERENCES dbo.Subjects (SubjectId),
    CONSTRAINT FK_Appointments_Packages FOREIGN KEY (StudentPackageId)
        REFERENCES dbo.StudentPackages (StudentPackageId),
    CONSTRAINT CK_Appointments_Status CHECK (Status IN
        (N'Confirmed', N'Completed', N'NoShow', N'Cancelled_Student', N'Cancelled_Instructor')),
    CONSTRAINT CK_Appointments_ClosedAt CHECK (
        (Status =  N'Confirmed' AND ClosedAt IS NULL) OR
        (Status <> N'Confirmed' AND ClosedAt IS NOT NULL))
);
GO

-- FILTERED UNIQUE INDEX: bir slotta en fazla 1 AKTIF randevu olabilir.
-- Iptal edilenler filtre disinda kalir, boylece iptal edilen slot tekrar satilabilir.
CREATE UNIQUE INDEX UX_Appointments_ActiveSlot
    ON dbo.Appointments (SlotId)
    WHERE Status IN (N'Confirmed', N'Completed', N'NoShow');
GO

CREATE INDEX IX_Appointments_Student ON dbo.Appointments (StudentId);
GO

/* =====================================================================
   9. PAYMENTS - Odemeler ve escrow (emanet) akisi
   Her randevunun tam 1 odeme kaydi vardir (UQ_Payments_Appointment).

   Para her an su dort parcaya bolunur (CK_Payments_Split):
       GrossAmount = RefundAmount + CommissionAmount + InstructorNet
   In_Escrow iken CommissionAmount / InstructorNet "planlanan" dagilimdir;
   para henuz kimseye gecmemistir. Ders bitince Released olur ve
   InstructorNet egitmenin cuzdanina eklenir. Iptalde dagilim yeniden
   hesaplanir (Refunded / Partially_Refunded).

   CommissionRate rezervasyon anindaki oranin KOPYASIDIR; admin orani sonradan
   degistirse bile eski odemeler degismez.
   Finansal kayit oldugu icin randevu silinse bile CASCADE ile silinmez.
   ===================================================================== */
CREATE TABLE dbo.Payments (
    PaymentId         INT IDENTITY(1,1) NOT NULL,
    AppointmentId     INT               NOT NULL,
    Source            NVARCHAR(10)      NOT NULL,   -- 'Kart' veya 'Paket'
    GrossAmount       DECIMAL(10,2)     NOT NULL,   -- brut: ogrencinin odedigi
    CommissionRate    DECIMAL(4,3)      NOT NULL,
    CommissionAmount  DECIMAL(10,2)     NOT NULL,   -- platformun payi
    InstructorNet     DECIMAL(10,2)     NOT NULL,   -- egitmene net
    RefundAmount      DECIMAL(10,2)     NOT NULL CONSTRAINT DF_Payments_Refund DEFAULT 0,
    Status            NVARCHAR(20)      NOT NULL CONSTRAINT DF_Payments_Status DEFAULT N'In_Escrow',
    CreatedAt         DATETIME2(0)      NOT NULL CONSTRAINT DF_Payments_CreatedAt DEFAULT SYSDATETIME(),
    SettledAt         DATETIME2(0)      NULL,       -- serbest birakma / iade zamani

    CONSTRAINT PK_Payments PRIMARY KEY (PaymentId),
    CONSTRAINT UQ_Payments_Appointment UNIQUE (AppointmentId),
    CONSTRAINT FK_Payments_Appointments FOREIGN KEY (AppointmentId)
        REFERENCES dbo.Appointments (AppointmentId),
    CONSTRAINT CK_Payments_Source  CHECK (Source IN (N'Kart', N'Paket')),
    CONSTRAINT CK_Payments_Status  CHECK (Status IN
        (N'In_Escrow', N'Released', N'Refunded', N'Partially_Refunded')),
    CONSTRAINT CK_Payments_Rate    CHECK (CommissionRate BETWEEN 0 AND 0.150),
    CONSTRAINT CK_Payments_NonNeg  CHECK (GrossAmount > 0 AND CommissionAmount >= 0
                                          AND InstructorNet >= 0 AND RefundAmount >= 0),
    CONSTRAINT CK_Payments_Split   CHECK (GrossAmount = RefundAmount + CommissionAmount + InstructorNet),
    CONSTRAINT CK_Payments_Settled CHECK (
        (Status =  N'In_Escrow' AND SettledAt IS NULL AND RefundAmount = 0) OR
        (Status <> N'In_Escrow' AND SettledAt IS NOT NULL))
);
GO

/* =====================================================================
   10. REVIEWS - Ders sonrasi yorum ve puan
   Her randevuya en fazla 1 yorum. "Sadece tamamlanan derse yorum"
   kurali sp_AddReview icinde kontrol edilir. Ortalama puan trigger ile
   guncellenir (trg_Reviews_UpdateRating).
   ===================================================================== */
CREATE TABLE dbo.Reviews (
    ReviewId       INT IDENTITY(1,1) NOT NULL,
    AppointmentId  INT               NOT NULL,
    Rating         TINYINT           NOT NULL,
    Comment        NVARCHAR(1000)    NULL,
    CreatedAt      DATETIME2(0)      NOT NULL CONSTRAINT DF_Reviews_CreatedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Reviews PRIMARY KEY (ReviewId),
    CONSTRAINT UQ_Reviews_Appointment UNIQUE (AppointmentId),
    CONSTRAINT FK_Reviews_Appointments FOREIGN KEY (AppointmentId)
        REFERENCES dbo.Appointments (AppointmentId),
    CONSTRAINT CK_Reviews_Rating CHECK (Rating BETWEEN 1 AND 5)
);
GO

/* =====================================================================
   11. LESSON_MATERIALS - Ders materyalleri (PDF, link, odev)
   Randevuya baglidir (slota degil): iptal edilen slot baska ogrenciye
   satilabilecegi icin materyal o randevuya aittir.
   Dosyanin kendisi degil, yolu / linki saklanir.
   ===================================================================== */
CREATE TABLE dbo.LessonMaterials (
    MaterialId     INT IDENTITY(1,1) NOT NULL,
    AppointmentId  INT               NOT NULL,
    MaterialType   NVARCHAR(10)      NOT NULL,
    Title          NVARCHAR(200)     NOT NULL,
    Url            NVARCHAR(500)     NOT NULL,
    UploadedAt     DATETIME2(0)      NOT NULL CONSTRAINT DF_Materials_UploadedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_LessonMaterials PRIMARY KEY (MaterialId),
    CONSTRAINT FK_Materials_Appointments FOREIGN KEY (AppointmentId)
        REFERENCES dbo.Appointments (AppointmentId),
    CONSTRAINT CK_Materials_Type CHECK (MaterialType IN (N'PDF', N'Link', N'Odev'))
);
GO

CREATE INDEX IX_Materials_Appointment ON dbo.LessonMaterials (AppointmentId);
GO

/* =====================================================================
   12. COMPLAINTS - Sikayetler (admin arabuluculugu)
   ===================================================================== */
CREATE TABLE dbo.Complaints (
    ComplaintId    INT IDENTITY(1,1) NOT NULL,
    AppointmentId  INT               NOT NULL,
    OpenedBy       INT               NOT NULL,
    Description    NVARCHAR(1000)    NOT NULL,
    Status         NVARCHAR(20)      NOT NULL CONSTRAINT DF_Complaints_Status DEFAULT N'Acik',
    AdminNote      NVARCHAR(1000)    NULL,
    ResolvedBy     INT               NULL,
    CreatedAt      DATETIME2(0)      NOT NULL CONSTRAINT DF_Complaints_CreatedAt DEFAULT SYSDATETIME(),
    ResolvedAt     DATETIME2(0)      NULL,

    CONSTRAINT PK_Complaints PRIMARY KEY (ComplaintId),
    CONSTRAINT FK_Complaints_Appointments FOREIGN KEY (AppointmentId)
        REFERENCES dbo.Appointments (AppointmentId),
    CONSTRAINT FK_Complaints_OpenedBy   FOREIGN KEY (OpenedBy)   REFERENCES dbo.Users (UserId),
    CONSTRAINT FK_Complaints_ResolvedBy FOREIGN KEY (ResolvedBy) REFERENCES dbo.Users (UserId),
    CONSTRAINT CK_Complaints_Status CHECK (Status IN (N'Acik', N'Cozuldu', N'Reddedildi')),
    CONSTRAINT CK_Complaints_Resolved CHECK (
        (Status =  N'Acik' AND ResolvedAt IS NULL AND ResolvedBy IS NULL) OR
        (Status <> N'Acik' AND ResolvedAt IS NOT NULL AND ResolvedBy IS NOT NULL))
);
GO
