

IF OBJECT_ID('DonNghi', 'U') IS NULL
BEGIN
    CREATE TABLE DonNghi (
        ma_don INT IDENTITY(1,1) PRIMARY KEY,
        ma_nv INT NOT NULL,
        loai NVARCHAR(50) NOT NULL,
        ngay_bat_dau DATE NOT NULL,
        ngay_ket_thuc DATE NOT NULL,
        ly_do NVARCHAR(300) NOT NULL,

        -- 0: Cho duyet
        -- 1: Da duyet
        -- 2: Tu choi
        -- 3: Da huy
        trang_thai TINYINT NOT NULL DEFAULT 0,

        ngay_tao DATETIME2 NOT NULL
            DEFAULT SYSDATETIME(),

        nguoi_duyet INT NULL,
        ngay_duyet DATETIME2 NULL,

        CONSTRAINT FK_DonNghi_NhanVien
            FOREIGN KEY (ma_nv)
            REFERENCES NhanVien(ma_nv),

        CONSTRAINT FK_DonNghi_NguoiDuyet
            FOREIGN KEY (nguoi_duyet)
            REFERENCES NhanVien(ma_nv),

        CONSTRAINT CK_DonNghi_Ngay
            CHECK (ngay_ket_thuc >= ngay_bat_dau),

        CONSTRAINT CK_DonNghi_TrangThai
            CHECK (trang_thai IN (0,1,2,3))
    );
END;
GO


/* ==========================================
   3. TAO INDEX
   ========================================== */

CREATE INDEX IX_DonNghi_MaNV
ON DonNghi(ma_nv);

CREATE INDEX IX_DonNghi_TrangThai
ON DonNghi(trang_thai);
GO


/* ==========================================
   4. NHAN VIEN GUI DON NGHI PHEP
   ========================================== */

CREATE OR ALTER PROCEDURE sp_GuiDonNghi
    @ma_nv INT,
    @loai NVARCHAR(50),
    @ngay_bat_dau DATE,
    @ngay_ket_thuc DATE,
    @ly_do NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM NhanVien
        WHERE ma_nv = @ma_nv
    )
        THROW 50001, N'Nhan vien khong ton tai!', 1;

    IF @ngay_bat_dau IS NULL
       OR @ngay_ket_thuc IS NULL
       OR @ngay_ket_thuc < @ngay_bat_dau
        THROW 50002, N'Ngay nghi khong hop le!', 1;

    IF NULLIF(LTRIM(RTRIM(@loai)), N'') IS NULL
       OR NULLIF(LTRIM(RTRIM(@ly_do)), N'') IS NULL
        THROW 50003, N'Vui long nhap day du thong tin!', 1;

    -- Kiem tra don nghi bi trung ngay
    IF EXISTS (
        SELECT 1
        FROM DonNghi
        WHERE ma_nv = @ma_nv
          AND trang_thai IN (0,1)
          AND @ngay_bat_dau <= ngay_ket_thuc
          AND @ngay_ket_thuc >= ngay_bat_dau
    )
        THROW 50004, N'Ngay nghi bi trung voi don khac!', 1;

    INSERT INTO DonNghi (
        ma_nv,
        loai,
        ngay_bat_dau,
        ngay_ket_thuc,
        ly_do
    )
    VALUES (
        @ma_nv,
        @loai,
        @ngay_bat_dau,
        @ngay_ket_thuc,
        @ly_do
    );

    SELECT
        SCOPE_IDENTITY() AS ma_don,
        N'Gui don thanh cong' AS thong_bao;
END;
GO


/* ==========================================
   5. NHAN VIEN XEM DON CUA MINH
   ========================================== */

CREATE OR ALTER PROCEDURE sp_XemDonNghi
    @ma_nv INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        d.ma_don,
        d.loai,
        d.ngay_bat_dau,
        d.ngay_ket_thuc,
        d.ly_do,
        CASE d.trang_thai
            WHEN 0 THEN N'Cho duyet'
            WHEN 1 THEN N'Da duyet'
            WHEN 2 THEN N'Tu choi'
            WHEN 3 THEN N'Da huy'
        END AS trang_thai,
        d.ngay_tao,
        nv.ten AS nguoi_duyet,
        d.ngay_duyet
    FROM DonNghi d
    LEFT JOIN NhanVien nv
        ON d.nguoi_duyet = nv.ma_nv
    WHERE d.ma_nv = @ma_nv
    ORDER BY d.ngay_tao DESC;
END;
GO


/* ==========================================
   6. QUAN LY XEM DANH SACH DON CHO DUYET
   ========================================== */

CREATE OR ALTER PROCEDURE sp_DonChoDuyet
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        d.ma_don,
        nv.ma_nv,
        nv.ten AS ten_nhan_vien,
        d.loai,
        d.ngay_bat_dau,
        d.ngay_ket_thuc,
        d.ly_do,
        d.ngay_tao
    FROM DonNghi d
    INNER JOIN NhanVien nv
        ON d.ma_nv = nv.ma_nv
    WHERE d.trang_thai = 0
    ORDER BY d.ngay_tao ASC;
END;
GO


/* ==========================================
   7. QUAN LY DUYET DON
   ========================================== */

CREATE OR ALTER PROCEDURE sp_DuyetDon
    @ma_don INT,
    @nguoi_duyet INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM NhanVien
        WHERE ma_nv = @nguoi_duyet
    )
        THROW 50005, N'Nguoi duyet khong ton tai!', 1;

    UPDATE DonNghi
    SET
        trang_thai = 1,
        nguoi_duyet = @nguoi_duyet,
        ngay_duyet = SYSDATETIME()
    WHERE ma_don = @ma_don
      AND trang_thai = 0;

    IF @@ROWCOUNT = 0
        THROW 50006, N'Don khong ton tai hoac da duoc xu ly!', 1;

    SELECT N'Duyet don thanh cong!' AS thong_bao;
END;
GO


/* ==========================================
   8. QUAN LY TU CHOI DON
   ========================================== */

CREATE OR ALTER PROCEDURE sp_TuChoiDon
    @ma_don INT,
    @nguoi_duyet INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM NhanVien
        WHERE ma_nv = @nguoi_duyet
    )
        THROW 50007, N'Nguoi duyet khong ton tai!', 1;

    UPDATE DonNghi
    SET
        trang_thai = 2,
        nguoi_duyet = @nguoi_duyet,
        ngay_duyet = SYSDATETIME()
    WHERE ma_don = @ma_don
      AND trang_thai = 0;

    IF @@ROWCOUNT = 0
        THROW 50008, N'Don khong ton tai hoac da duoc xu ly!', 1;

    SELECT N'Tu choi don thanh cong!' AS thong_bao;
END;
GO


/* ==========================================
   9. NHAN VIEN HUY DON CHO DUYET
   ========================================== */

CREATE OR ALTER PROCEDURE sp_HuyDonNghi
    @ma_don INT,
    @ma_nv INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE DonNghi
    SET trang_thai = 3
    WHERE ma_don = @ma_don
      AND ma_nv = @ma_nv
      AND trang_thai = 0;

    IF @@ROWCOUNT = 0
        THROW 50009, N'Khong the huy don nay!', 1;

    SELECT N'Huy don thanh cong!' AS thong_bao;
END;
GO


/* ==========================================
   10. THONG KE DON NGHI
   ========================================== */

CREATE OR ALTER PROCEDURE sp_ThongKeDonNghi
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        COUNT(*) AS tong_don,
        SUM(CASE WHEN trang_thai = 0 THEN 1 ELSE 0 END)
            AS cho_duyet,
        SUM(CASE WHEN trang_thai = 1 THEN 1 ELSE 0 END)
            AS da_duyet,
        SUM(CASE WHEN trang_thai = 2 THEN 1 ELSE 0 END)
            AS tu_choi,
        SUM(CASE WHEN trang_thai = 3 THEN 1 ELSE 0 END)
            AS da_huy
    FROM DonNghi;
END;
GO


/* ==========================================
   11. KIEM TRA DU LIEU
   ========================================== */

SELECT * FROM DonNghi;
GO
