/* =====================================================================
   04_procedures.sql
   Is kurallari: sistemdeki her "islem" bir stored procedure'dur.
   Arayuz tablolara dogrudan INSERT/UPDATE yapmaz, bu prosedurleri cagirir.

   Ortak desen:
     SET XACT_ABORT ON   -> herhangi bir hata transaction'i otomatik geri alir
     BEGIN TRY / BEGIN TRAN ... COMMIT
     BEGIN CATCH: ROLLBACK + THROW (hatayi cagirana iletir)

   @Now parametresi: islemin "simdiki zamani". Bos birakilirsa SYSDATETIME().
   Test ve sunumda zamani simule etmeye yarar (ornegin "dersten 1 saat once
   iptal" senaryosunu beklemeden denemek).

   Hata kodlari:  502xx rezervasyon / paket   503xx ders kapanisi / iptal
                  504xx yorum, materyal, sikayet   505xx kayit / slot
   ===================================================================== */
USE OzelDersDB;
GO

/* =====================================================================
   KAYIT VE TANIMLAR
   ===================================================================== */

/* ---------------------------------------------------------------------
   sp_RegisterUser - Yeni kullanici (uye ol). Egitmense Instructors kaydi da
   acilir (iki INSERT tek transaction: biri basarisizsa ikisi de geri alinir).
   Sifre: CRYPT_GEN_RANDOM ile 16 baytlik rastgele salt uretilir,
          HASHBYTES('SHA2_256', salt + sifre) ozeti saklanir.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_RegisterUser
    @FirstName       NVARCHAR(100),
    @LastName        NVARCHAR(100),
    @Email           NVARCHAR(200),
    @Phone           NVARCHAR(20)   = NULL,
    @UserRole        NVARCHAR(20),
    @HourlyRate      DECIMAL(10,2)  = NULL,
    @Bio             NVARCHAR(1000) = NULL,
    @UserId          INT            = NULL OUTPUT,
    @Password        NVARCHAR(100)  = NULL,
    @Headline        NVARCHAR(150)  = NULL,
    @City            NVARCHAR(50)   = NULL,
    @District        NVARCHAR(50)   = NULL,
    @LessonMode      NVARCHAR(10)   = N'Ikisi',
    @ExperienceYears TINYINT        = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

    BEGIN TRY
        IF @Password IS NULL OR LEN(@Password) < 6
            THROW 50506, N'Şifre en az 6 karakter olmalı.', 1;

        IF @UserRole = N'Egitmen' AND (@HourlyRate IS NULL OR @HourlyRate <= 0)
            THROW 50501, N'Eğitmen kaydı için geçerli bir saatlik ücret gerekli.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Users WHERE Email = @Email)
            THROW 50502, N'Bu e-posta adresi zaten kayıtlı.', 1;

        BEGIN TRAN;

        INSERT INTO dbo.Users (FirstName, LastName, Email, Phone, UserRole, PasswordHash, PasswordSalt)
        VALUES (@FirstName, @LastName, @Email, @Phone, @UserRole,
                HASHBYTES('SHA2_256', @Salt + CAST(@Password AS VARBINARY(200))), @Salt);

        SET @UserId = SCOPE_IDENTITY();

        IF @UserRole = N'Egitmen'
            INSERT INTO dbo.Instructors
                (InstructorId, HourlyRate, Bio, Headline, City, District, LessonMode, ExperienceYears)
            VALUES
                (@UserId, @HourlyRate, @Bio, @Headline, @City, @District, @LessonMode, @ExperienceYears);

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   sp_Login - Giris. Girilen sifre kayitli salt ile tekrar ozetlenir ve
   saklanan ozetle karsilastirilir (sifrenin kendisi hic saklanmaz).
   @UserRole: hangi giris ekranindan gelindigi (ogrenci / egitmen / admin).
   Hatali e-posta ile hatali sifre ayni mesaji verir: hangi e-postalarin
   kayitli oldugu disaridan anlasilamaz.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_Login
    @Email     NVARCHAR(200),
    @Password  NVARCHAR(100),
    @UserRole  NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UserId INT, @Role NVARCHAR(20), @IsActive BIT;

    SELECT @UserId = UserId, @Role = UserRole, @IsActive = IsActive
    FROM dbo.Users
    WHERE Email = @Email
      AND PasswordHash = HASHBYTES('SHA2_256', PasswordSalt + CAST(@Password AS VARBINARY(200)));

    IF @UserId IS NULL
        THROW 50507, N'E-posta veya şifre hatalı.', 1;
    IF @IsActive = 0
        THROW 50508, N'Bu hesap askıya alınmış.', 1;
    IF @Role <> @UserRole
        THROW 50509, N'Bu hesap bu giriş ekranına ait değil. Doğru sekmeden giriş yapın.', 1;

    SELECT UserId, FirstName, LastName, FirstName + N' ' + LastName AS FullName, UserRole, Email
    FROM dbo.Users
    WHERE UserId = @UserId;
END;
GO

/* ---------------------------------------------------------------------
   sp_UpdateInstructorProfile - Egitmen profilini duzenler ("profil olusturma")
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_UpdateInstructorProfile
    @InstructorId    INT,
    @Headline        NVARCHAR(150),
    @Bio             NVARCHAR(1000),
    @City            NVARCHAR(50),
    @District        NVARCHAR(50),
    @LessonMode      NVARCHAR(10),
    @ExperienceYears TINYINT,
    @HourlyRate      DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Instructors WHERE InstructorId = @InstructorId)
        THROW 50504, N'Geçerli bir eğitmen bulunamadı.', 1;

    -- Not: Ucret degisikligi sadece YENI rezervasyonlari etkiler; mevcut
    -- odemeler rezervasyon anindaki tutarla Payments'ta saklidir.
    UPDATE dbo.Instructors
    SET Headline = @Headline, Bio = @Bio, City = @City, District = @District,
        LessonMode = @LessonMode, ExperienceYears = @ExperienceYears, HourlyRate = @HourlyRate
    WHERE InstructorId = @InstructorId;
END;
GO

/* ---------------------------------------------------------------------
   sp_AddInstructorSubject - Egitmene ders ekler (ozel komisyon opsiyonel)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_AddInstructorSubject
    @InstructorId   INT,
    @SubjectId      INT,
    @CommissionRate DECIMAL(4,3) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.InstructorSubjects
               WHERE InstructorId = @InstructorId AND SubjectId = @SubjectId)
        THROW 50503, N'Eğitmen bu dersi zaten veriyor.', 1;

    INSERT INTO dbo.InstructorSubjects (InstructorId, SubjectId, CommissionRate)
    VALUES (@InstructorId, @SubjectId, @CommissionRate);
END;
GO

/* ---------------------------------------------------------------------
   sp_OpenSlot - Egitmen musaitlik slotu acar.
   Cakisma kontrolu trg_Slots_NoOverlap trigger'inda.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_OpenSlot
    @InstructorId INT,
    @StartTime    DATETIME2(0),
    @DurationMin  INT          = 60,
    @Now          DATETIME2(0) = NULL,
    @SlotId       INT          = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    IF NOT EXISTS (SELECT 1 FROM dbo.Instructors i JOIN dbo.Users u ON u.UserId = i.InstructorId
                   WHERE i.InstructorId = @InstructorId AND u.IsActive = 1)
        THROW 50504, N'Geçerli bir eğitmen bulunamadı.', 1;

    IF @StartTime <= @Now
        THROW 50505, N'Geçmiş bir zamana slot açılamaz.', 1;

    INSERT INTO dbo.AvailabilitySlots (InstructorId, StartTime, EndTime)
    VALUES (@InstructorId, @StartTime, DATEADD(MINUTE, @DurationMin, @StartTime));

    SET @SlotId = SCOPE_IDENTITY();
END;
GO

/* =====================================================================
   PAKET SATIN ALMA
   ===================================================================== */

/* ---------------------------------------------------------------------
   sp_PurchasePackage - Ogrenci paket satin alir.
   Fiyat = DersSayisi * SaatlikUcret * (1 - Indirim)   (fn_PackagePrice)
   Birim ders degeri = Fiyat / DersSayisi
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_PurchasePackage
    @StudentId          INT,
    @PackageTemplateId  INT,
    @Now                DATETIME2(0) = NULL,
    @StudentPackageId   INT          = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Lessons INT, @ValidDays INT, @Price DECIMAL(10,2);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @StudentId AND UserRole = N'Ogrenci' AND IsActive = 1)
        THROW 50211, N'Geçerli bir öğrenci bulunamadı.', 1;

    SELECT @Lessons   = LessonCount,
           @ValidDays = ValidDays,
           @Price     = dbo.fn_PackagePrice(PackageTemplateId)
    FROM dbo.PackageTemplates
    WHERE PackageTemplateId = @PackageTemplateId AND IsActive = 1;

    IF @Lessons IS NULL
        THROW 50212, N'Paket bulunamadı veya satışta değil.', 1;

    INSERT INTO dbo.StudentPackages
        (StudentId, PackageTemplateId, TotalLessons, RemainingLessons, PricePaid, UnitPrice, PurchasedAt, ExpiresAt)
    VALUES
        (@StudentId, @PackageTemplateId, @Lessons, @Lessons, @Price,
         ROUND(@Price / @Lessons, 2), @Now, DATEADD(DAY, @ValidDays, @Now));

    SET @StudentPackageId = SCOPE_IDENTITY();
END;
GO

/* =====================================================================
   REZERVASYON
   ===================================================================== */

/* ---------------------------------------------------------------------
   sp_BookAppointment - "Ogrenci slotu secer ve oder"
   1. Ogrenci, slot ve egitmen-ders eslesmesi dogrulanir.
   2. Slot UPDLOCK ile kilitlenir: ayni anda iki ogrenci ayni slotu alamaz.
   3. Ucret:  Kart  -> SaatlikUcret * Sure
              Paket -> paketin birim ders degeri, kalan hak 1 azalir
   4. Komisyon orani fn_GetCommissionRate ile bulunur ve odemeye kopyalanir.
   5. Para "In_Escrow" (platform havuzunda) bekler; egitmene HENUZ gecmez.
   6. Slot IsBooked = 1 olur.
   Ogrenci cakismasi trg_Appointments_StudentNoOverlap ile engellenir.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_BookAppointment
    @StudentId         INT,
    @SlotId            INT,
    @SubjectId         INT,
    @StudentPackageId  INT          = NULL,   -- doluysa paket kredisi kullanilir
    @Now               DATETIME2(0) = NULL,
    @AppointmentId     INT          = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @InstructorId INT, @Start DATETIME2(0), @End DATETIME2(0), @IsBooked BIT,
            @HourlyRate DECIMAL(10,2), @Minutes INT, @Gross DECIMAL(10,2),
            @CommRate DECIMAL(4,3), @Commission DECIMAL(10,2), @Source NVARCHAR(10) = N'Kart';

    DECLARE @PkgStudent INT, @PkgInstructor INT, @PkgSubject INT,
            @PkgRemaining INT, @PkgExpires DATETIME2(0), @PkgUnit DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRAN;

        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @StudentId AND UserRole = N'Ogrenci' AND IsActive = 1)
            THROW 50201, N'Geçerli bir öğrenci bulunamadı.', 1;

        -- Slotu kilitleyerek oku (UPDLOCK + HOLDLOCK: transaction bitene kadar
        -- baska bir oturum bu slotu ayni anda rezerve edemez)
        SELECT @InstructorId = sl.InstructorId,
               @Start        = sl.StartTime,
               @End          = sl.EndTime,
               @IsBooked     = sl.IsBooked,
               @HourlyRate   = i.HourlyRate
        FROM dbo.AvailabilitySlots sl WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.Instructors i ON i.InstructorId = sl.InstructorId
        WHERE sl.SlotId = @SlotId;

        IF @InstructorId IS NULL
            THROW 50202, N'Slot bulunamadı.', 1;
        IF @IsBooked = 1
            THROW 50203, N'Bu slot daha önce rezerve edilmiş.', 1;
        IF @Start <= @Now
            THROW 50204, N'Geçmiş veya başlamış bir slot için randevu alınamaz.', 1;

        SET @CommRate = dbo.fn_GetCommissionRate(@InstructorId, @SubjectId);
        IF @CommRate IS NULL
            THROW 50205, N'Bu eğitmen seçilen dersi vermiyor.', 1;

        SET @Minutes = DATEDIFF(MINUTE, @Start, @End);

        IF @StudentPackageId IS NULL
        BEGIN
            -- Tekil ders: karttan cekilen tutar
            SET @Gross = CAST(@HourlyRate * @Minutes / 60.0 AS DECIMAL(10,2));
        END
        ELSE
        BEGIN
            -- Paketli ders: karttan para cekilmez, krediden 1 ders dusulur
            SELECT @PkgStudent    = sp.StudentId,
                   @PkgInstructor = pt.InstructorId,
                   @PkgSubject    = pt.SubjectId,
                   @PkgRemaining  = sp.RemainingLessons,
                   @PkgExpires    = sp.ExpiresAt,
                   @PkgUnit       = sp.UnitPrice
            FROM dbo.StudentPackages sp WITH (UPDLOCK)
            JOIN dbo.PackageTemplates pt ON pt.PackageTemplateId = sp.PackageTemplateId
            WHERE sp.StudentPackageId = @StudentPackageId;

            IF @PkgStudent IS NULL OR @PkgStudent <> @StudentId
                THROW 50206, N'Paket bu öğrenciye ait değil.', 1;
            IF @PkgInstructor <> @InstructorId OR @PkgSubject <> @SubjectId
                THROW 50207, N'Paket bu eğitmen / ders için geçerli değil.', 1;
            IF @PkgRemaining = 0
                THROW 50208, N'Pakette ders hakkı kalmadı.', 1;
            IF @PkgExpires < @Start
                THROW 50209, N'Paketin süresi ders tarihinden önce doluyor.', 1;
            IF @Minutes <> 60
                THROW 50210, N'Paket kredisi sadece 60 dakikalık derslerde kullanılabilir.', 1;

            SET @Gross  = @PkgUnit;
            SET @Source = N'Paket';

            UPDATE dbo.StudentPackages
            SET RemainingLessons = RemainingLessons - 1
            WHERE StudentPackageId = @StudentPackageId;
        END;

        SET @Commission = ROUND(@Gross * @CommRate, 2);

        INSERT INTO dbo.Appointments (SlotId, StudentId, SubjectId, StudentPackageId, CreatedAt)
        VALUES (@SlotId, @StudentId, @SubjectId, @StudentPackageId, @Now);

        SET @AppointmentId = SCOPE_IDENTITY();

        -- Para escrow'a: planlanan dagilim yazilir ama kimseye aktarilmaz
        INSERT INTO dbo.Payments
            (AppointmentId, Source, GrossAmount, CommissionRate, CommissionAmount, InstructorNet, CreatedAt)
        VALUES
            (@AppointmentId, @Source, @Gross, @CommRate, @Commission, @Gross - @Commission, @Now);

        UPDATE dbo.AvailabilitySlots SET IsBooked = 1 WHERE SlotId = @SlotId;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

/* =====================================================================
   DERS KAPANISI: tamamlama / devamsizlik / iptal
   ===================================================================== */

/* ---------------------------------------------------------------------
   sp_CompleteAppointment - "Ders tamamlandi onayi"
   Escrow serbest birakilir, net tutar egitmenin cuzdanina gecer.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_CompleteAppointment
    @AppointmentId INT,
    @InstructorId  INT,
    @Now           DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Status NVARCHAR(30), @SlotInstructor INT, @End DATETIME2(0), @Net DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRAN;

        SELECT @Status         = a.Status,
               @SlotInstructor = sl.InstructorId,
               @End            = sl.EndTime,
               @Net            = p.InstructorNet
        FROM dbo.Appointments a WITH (UPDLOCK)
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
        JOIN dbo.Payments p           ON p.AppointmentId = a.AppointmentId
        WHERE a.AppointmentId = @AppointmentId;

        IF @Status IS NULL
            THROW 50301, N'Randevu bulunamadı.', 1;
        IF @SlotInstructor <> @InstructorId
            THROW 50302, N'Bu randevu bu eğitmene ait değil.', 1;
        IF @Status <> N'Confirmed'
            THROW 50303, N'Sadece onaylı (Confirmed) randevu kapatılabilir.', 1;
        IF @Now < @End
            THROW 50304, N'Ders bitmeden tamamlandı olarak işaretlenemez.', 1;

        UPDATE dbo.Appointments
        SET Status = N'Completed', ClosedAt = @Now
        WHERE AppointmentId = @AppointmentId;

        UPDATE dbo.Payments
        SET Status = N'Released', SettledAt = @Now
        WHERE AppointmentId = @AppointmentId;

        UPDATE dbo.Instructors
        SET WalletBalance = WalletBalance + @Net
        WHERE InstructorId = @InstructorId;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   sp_ReportNoShow - "Devamsizlik": ogrenci iptal etmeden gelmedi.
   Ucret iade edilmez; ders yapilmis gibi egitmenin cuzdanina aktarilir.
   Sadece egitmen bildirebilir, o da ders basladiktan sonra.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ReportNoShow
    @AppointmentId INT,
    @InstructorId  INT,
    @Now           DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Status NVARCHAR(30), @SlotInstructor INT, @Start DATETIME2(0), @Net DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRAN;

        SELECT @Status         = a.Status,
               @SlotInstructor = sl.InstructorId,
               @Start          = sl.StartTime,
               @Net            = p.InstructorNet
        FROM dbo.Appointments a WITH (UPDLOCK)
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
        JOIN dbo.Payments p           ON p.AppointmentId = a.AppointmentId
        WHERE a.AppointmentId = @AppointmentId;

        IF @Status IS NULL
            THROW 50301, N'Randevu bulunamadı.', 1;
        IF @SlotInstructor <> @InstructorId
            THROW 50302, N'Bu randevu bu eğitmene ait değil.', 1;
        IF @Status <> N'Confirmed'
            THROW 50303, N'Sadece onaylı (Confirmed) randevu kapatılabilir.', 1;
        IF @Now < @Start
            THROW 50305, N'Devamsızlık ancak ders başladıktan sonra bildirilebilir.', 1;

        UPDATE dbo.Appointments
        SET Status = N'NoShow', ClosedAt = @Now
        WHERE AppointmentId = @AppointmentId;

        UPDATE dbo.Payments
        SET Status = N'Released', SettledAt = @Now
        WHERE AppointmentId = @AppointmentId;

        UPDATE dbo.Instructors
        SET WalletBalance = WalletBalance + @Net
        WHERE InstructorId = @InstructorId;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   sp_CancelAppointment - Iptal ve iade senaryolari
   Iptal eden kisi @UserId'den anlasilir (randevunun ogrencisi mi egitmeni mi).

   Ogrenci iptali  -> iade orani fn_StudentRefundRate (%100 / %75 / %50)
                      kalan kisim egitmene telafi payi (normal komisyonla)
   Egitmen iptali  -> %100 iade, platform komisyon almaz
   Paketli derste %100 iade = ders hakki geri yuklenir;
   kismi iadede hak kullanilmis sayilir, iade kismi ogrenciye para olarak doner.
   Her durumda slot tekrar satisa acilir (IsBooked = 0).
   Sonuc olarak iade oranini ve tutarlarini tek satir dondurur.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_CancelAppointment
    @AppointmentId INT,
    @UserId        INT,
    @Now           DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Status NVARCHAR(30), @StudentId INT, @InstructorId INT, @SlotId INT,
            @Start DATETIME2(0), @PackageId INT, @Gross DECIMAL(10,2), @CommRate DECIMAL(4,3),
            @NewStatus NVARCHAR(30), @RefundRate DECIMAL(4,3),
            @Refund DECIMAL(10,2), @Kept DECIMAL(10,2), @Commission DECIMAL(10,2), @Net DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRAN;

        SELECT @Status       = a.Status,
               @StudentId    = a.StudentId,
               @InstructorId = sl.InstructorId,
               @SlotId       = sl.SlotId,
               @Start        = sl.StartTime,
               @PackageId    = a.StudentPackageId,
               @Gross        = p.GrossAmount,
               @CommRate     = p.CommissionRate
        FROM dbo.Appointments a WITH (UPDLOCK)
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
        JOIN dbo.Payments p           ON p.AppointmentId = a.AppointmentId
        WHERE a.AppointmentId = @AppointmentId;

        IF @Status IS NULL
            THROW 50301, N'Randevu bulunamadı.', 1;
        IF @Status <> N'Confirmed'
            THROW 50303, N'Sadece onaylı (Confirmed) randevu iptal edilebilir.', 1;
        IF @Now >= @Start
            THROW 50306, N'Başlamış bir ders iptal edilemez.', 1;

        IF @UserId = @StudentId
        BEGIN
            SET @NewStatus  = N'Cancelled_Student';
            SET @RefundRate = dbo.fn_StudentRefundRate(@Start, @Now);
        END
        ELSE IF @UserId = @InstructorId
        BEGIN
            SET @NewStatus  = N'Cancelled_Instructor';
            SET @RefundRate = 1.000;
        END
        ELSE
            THROW 50307, N'Bu randevuyu sadece öğrencisi veya eğitmeni iptal edebilir.', 1;

        SET @Refund     = ROUND(@Gross * @RefundRate, 2);
        SET @Kept       = @Gross - @Refund;                -- egitmene kalan telafi (brut)
        SET @Commission = ROUND(@Kept * @CommRate, 2);     -- %100 iadede 0 olur
        SET @Net        = @Kept - @Commission;

        UPDATE dbo.Appointments
        SET Status = @NewStatus, ClosedAt = @Now
        WHERE AppointmentId = @AppointmentId;

        UPDATE dbo.Payments
        SET RefundAmount     = @Refund,
            CommissionAmount = @Commission,
            InstructorNet    = @Net,
            Status           = CASE WHEN @Refund = @Gross THEN N'Refunded' ELSE N'Partially_Refunded' END,
            SettledAt        = @Now
        WHERE AppointmentId = @AppointmentId;

        IF @Net > 0
            UPDATE dbo.Instructors
            SET WalletBalance = WalletBalance + @Net
            WHERE InstructorId = @InstructorId;

        IF @PackageId IS NOT NULL AND @Refund = @Gross
            UPDATE dbo.StudentPackages
            SET RemainingLessons = RemainingLessons + 1
            WHERE StudentPackageId = @PackageId;

        -- Iptal edilen slot tekrar diger ogrencilere acilir
        UPDATE dbo.AvailabilitySlots SET IsBooked = 0 WHERE SlotId = @SlotId;

        COMMIT;

        SELECT @NewStatus  AS NewStatus,
               @RefundRate AS RefundRate,
               @Refund     AS RefundAmount,
               @Net        AS InstructorCompensation,
               @Commission AS PlatformCommission,
               CASE WHEN @PackageId IS NOT NULL AND @Refund = @Gross THEN 1 ELSE 0 END AS CreditRestored;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

/* =====================================================================
   YORUM, MATERYAL, SIKAYET
   ===================================================================== */

/* ---------------------------------------------------------------------
   sp_AddReview - Sadece tamamlanan derse, sadece o dersin ogrencisi,
   bir kez yorum yapabilir. Ortalama puani trigger gunceller.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_AddReview
    @AppointmentId INT,
    @StudentId     INT,
    @Rating        TINYINT,
    @Comment       NVARCHAR(1000) = NULL,
    @Now           DATETIME2(0)   = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Status NVARCHAR(30), @Owner INT;

    SELECT @Status = Status, @Owner = StudentId
    FROM dbo.Appointments
    WHERE AppointmentId = @AppointmentId;

    IF @Status IS NULL
        THROW 50401, N'Randevu bulunamadı.', 1;
    IF @Owner <> @StudentId
        THROW 50402, N'Sadece dersi alan öğrenci yorum yapabilir.', 1;
    IF @Status <> N'Completed'
        THROW 50403, N'Sadece tamamlanan derslere yorum yapılabilir.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Reviews WHERE AppointmentId = @AppointmentId)
        THROW 50404, N'Bu derse zaten yorum yapılmış.', 1;

    INSERT INTO dbo.Reviews (AppointmentId, Rating, Comment, CreatedAt)
    VALUES (@AppointmentId, @Rating, @Comment, @Now);
END;
GO

/* ---------------------------------------------------------------------
   sp_AddMaterial - Egitmen randevuya ozel materyal / odev yukler.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_AddMaterial
    @AppointmentId INT,
    @InstructorId  INT,
    @MaterialType  NVARCHAR(10),
    @Title         NVARCHAR(200),
    @Url           NVARCHAR(500),
    @Now           DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    DECLARE @Status NVARCHAR(30), @SlotInstructor INT;

    SELECT @Status = a.Status, @SlotInstructor = sl.InstructorId
    FROM dbo.Appointments a
    JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
    WHERE a.AppointmentId = @AppointmentId;

    IF @Status IS NULL
        THROW 50405, N'Randevu bulunamadı.', 1;
    IF @SlotInstructor <> @InstructorId
        THROW 50406, N'Sadece dersin eğitmeni materyal yükleyebilir.', 1;
    IF @Status LIKE N'Cancelled%'
        THROW 50407, N'İptal edilmiş derse materyal yüklenemez.', 1;

    INSERT INTO dbo.LessonMaterials (AppointmentId, MaterialType, Title, Url, UploadedAt)
    VALUES (@AppointmentId, @MaterialType, @Title, @Url, @Now);
END;
GO

/* ---------------------------------------------------------------------
   sp_OpenComplaint - Ogrenci veya egitmen bir randevu icin sikayet acar.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_OpenComplaint
    @AppointmentId INT,
    @UserId        INT,
    @Description   NVARCHAR(1000),
    @Now           DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Appointments a
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
        WHERE a.AppointmentId = @AppointmentId
          AND @UserId IN (a.StudentId, sl.InstructorId)
    )
        THROW 50408, N'Sadece randevunun öğrencisi veya eğitmeni şikayet açabilir.', 1;

    INSERT INTO dbo.Complaints (AppointmentId, OpenedBy, Description, CreatedAt)
    VALUES (@AppointmentId, @UserId, @Description, @Now);
END;
GO

/* ---------------------------------------------------------------------
   sp_ResolveComplaint - Admin sikayeti sonuclandirir (arabuluculuk).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ResolveComplaint
    @ComplaintId INT,
    @AdminId     INT,
    @NewStatus   NVARCHAR(20),         -- 'Cozuldu' veya 'Reddedildi'
    @AdminNote   NVARCHAR(1000) = NULL,
    @Now         DATETIME2(0)   = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Now = ISNULL(@Now, SYSDATETIME());

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @AdminId AND UserRole = N'Admin')
        THROW 50409, N'Şikayetleri sadece admin sonuçlandırabilir.', 1;
    IF @NewStatus NOT IN (N'Cozuldu', N'Reddedildi')
        THROW 50410, N'Geçersiz şikayet durumu.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Complaints WHERE ComplaintId = @ComplaintId AND Status = N'Acik')
        THROW 50411, N'Açık bir şikayet bulunamadı.', 1;

    UPDATE dbo.Complaints
    SET Status = @NewStatus, AdminNote = @AdminNote, ResolvedBy = @AdminId, ResolvedAt = @Now
    WHERE ComplaintId = @ComplaintId;
END;
GO
