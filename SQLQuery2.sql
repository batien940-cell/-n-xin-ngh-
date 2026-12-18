
-- 1. TAO DATABASE
CREATE DATABASE QuanLyNghiPhep;
GO

USE QuanLyNghiPhep;
GO


-- 2. TAO BANG NHAN VIEN
CREATE TABLE NhanVien (
    ma_nv INT IDENTITY(1,1) PRIMARY KEY,
    ho_ten NVARCHAR(100) NOT NULL,
    vai_tro NVARCHAR(20) NOT NULL
);
GO


-- 3. TAO BANG DON NGHI
CREATE TABLE DonNghi (
    ma_don INT IDENTITY(1,1) PRIMARY KEY,
    ma_nv INT NOT NULL,
    loai_nghi NVARCHAR(50) NOT NULL,
    ngay_bat_dau DATE NOT NULL,
    ngay_ket_thuc DATE NOT NULL,
    ly_do NVARCHAR(300) NOT NULL,

    -- 0: Cho duyet
    -- 1: Da duyet
    -- 2: Tu choi
    trang_thai TINYINT DEFAULT 0,

    ngay_tao DATETIME2 DEFAULT SYSDATETIME(),
    nguoi_duyet INT NULL,
    ngay_duyet DATETIME2 NULL,

    FOREIGN KEY (ma_nv) REFERENCES NhanVien(ma_nv),
    FOREIGN KEY (nguoi_duyet) REFERENCES NhanVien(ma_nv),

    CHECK (ngay_ket_thuc >= ngay_bat_dau),
    CHECK (trang_thai IN (0,1,2))
);
GO


-- 4. NHAN VIEN GUI DON
CREATE PROCEDURE sp_GuiDonNghi
    @ma_nv INT,
    @loai_nghi NVARCHAR(50),
    @ngay_bat_dau DATE,
    @ngay_ket_thuc DATE,
    @ly_do NVARCHAR(300)
AS
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM NhanVien
        WHERE ma_nv = @ma_nv
    )
        THROW 50001, N'Nhan vien khong ton tai!', 1;

    IF @ngay_ket_thuc < @ngay_bat_dau
        THROW 50002, N'Ngay nghi khong hop le!', 1;

    IF EXISTS (
        SELECT 1 FROM DonNghi
        WHERE ma_nv = @ma_nv
        AND trang_thai IN (0,1)
        AND @ngay_bat_dau <= ngay_ket_thuc
        AND @ngay_ket_thuc >= ngay_bat_dau
    )
        THROW 50003, N'Ngay nghi bi trung!', 1;

    INSERT INTO DonNghi (
        ma_nv, loai_nghi,
        ngay_bat_dau, ngay_ket_thuc, ly_do
    )
    VALUES (
        @ma_nv, @loai_nghi,
        @ngay_bat_dau, @ngay_ket_thuc, @ly_do
    );

    SELECT N'Gui don thanh cong!' AS thong_bao;
END;
GO


-- 5. QUAN LY XEM DON CHO DUYET
CREATE PROCEDURE sp_DonChoDuyet
AS
BEGIN
    SELECT
        d.ma_don,
        nv.ho_ten,
        d.loai_nghi,
        d.ngay_bat_dau,
        d.ngay_ket_thuc,
        d.ly_do
    FROM DonNghi d
    JOIN NhanVien nv ON d.ma_nv = nv.ma_nv
    WHERE d.trang_thai = 0;
END;
GO


-- 6. QUAN LY DUYET DON
CREATE PROCEDURE sp_DuyetDon
    @ma_don INT,
    @nguoi_duyet INT
AS
BEGIN
    UPDATE DonNghi
    SET trang_thai = 1,
        nguoi_duyet = @nguoi_duyet,
        ngay_duyet = SYSDATETIME()
    WHERE ma_don = @ma_don
      AND trang_thai = 0;

    IF @@ROWCOUNT = 0
        THROW 50004, N'Don khong ton tai hoac da xu ly!', 1;
END;
GO


-- 7. QUAN LY TU CHOI DON
CREATE PROCEDURE sp_TuChoiDon
    @ma_don INT,
    @nguoi_duyet INT
AS
BEGIN
    UPDATE DonNghi
    SET trang_thai = 2,
        nguoi_duyet = @nguoi_duyet,
        ngay_duyet = SYSDATETIME()
    WHERE ma_don = @ma_don
      AND trang_thai = 0;

    IF @@ROWCOUNT = 0
        THROW 50005, N'Don khong ton tai hoac da xu ly!', 1;
END;
GO


-- 8. NHAN VIEN XEM KET QUA DON
CREATE PROCEDURE sp_XemDonNghi
    @ma_nv INT
AS
BEGIN
    SELECT
        ma_don,
        loai_nghi,
        ngay_bat_dau,
        ngay_ket_thuc,
        ly_do,
        CASE trang_thai
            WHEN 0 THEN N'Cho duyet'
            WHEN 1 THEN N'Da duyet'
            WHEN 2 THEN N'Tu choi'
        END AS trang_thai,
        ngay_tao,
        ngay_duyet
    FROM DonNghi
    WHERE ma_nv = @ma_nv;
END;
GO


-- 9. KIEM TRA DU LIEU
SELECT * FROM NhanVien;
SELECT * FROM DonNghi;
GO
