/* =====================================================================
   CSDL RÚT GỌN NGHIỆP VỤ MƯỢN – TRẢ  (11 bảng)
   Theo: thiet-ke-muon-tra-rut-gon.md (cập nhật 01/12/2026)
   Hệ quản trị: SQL Server 2017+
   Nguyên tắc: client kiểm tra quy tắc và tính tiền; server giữ toàn vẹn
   (khóa, CHECK, index chống mượn trùng, sinh mã ĐKCB, giao tác).
   Chạy cả file một lần trong SSMS (F5). Chạy lại sẽ xóa CSDL cũ.
   ===================================================================== */
USE master;
GO
IF DB_ID(N'QuanLyThuVien') IS NOT NULL
BEGIN
    ALTER DATABASE QuanLyThuVien SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE QuanLyThuVien;
END
GO
CREATE DATABASE QuanLyThuVien COLLATE Vietnamese_CI_AS;
GO
USE QuanLyThuVien;
GO

/* ============================ 1. BẢNG ============================ */

CREATE TABLE ChinhSachMuon (
    MaChinhSach   VARCHAR(10)   NOT NULL CONSTRAINT PK_ChinhSachMuon PRIMARY KEY,
    TenChinhSach  NVARCHAR(100) NOT NULL,
    SoThangMuon   TINYINT       NOT NULL CONSTRAINT CK_CSM_SoThang CHECK (SoThangMuon > 0),
    NguongNgay    SMALLINT      NOT NULL CONSTRAINT CK_CSM_Nguong  CHECK (NguongNgay > 0),
    MucPhat1      INT           NOT NULL CONSTRAINT CK_CSM_Phat1   CHECK (MucPhat1 >= 0),
    MucPhat2      INT           NOT NULL CONSTRAINT CK_CSM_Phat2   CHECK (MucPhat2 >= 0)
);

CREATE TABLE LoaiTaiLieu (
    MaLoai       VARCHAR(10)   NOT NULL CONSTRAINT PK_LoaiTaiLieu PRIMARY KEY,
    TenLoai      NVARCHAR(100) NOT NULL,
    MaChinhSach  VARCHAR(10)   NOT NULL
        CONSTRAINT FK_Loai_ChinhSach REFERENCES ChinhSachMuon(MaChinhSach)
);

CREATE TABLE ThamSo (
    MaThamSo  VARCHAR(30)   NOT NULL CONSTRAINT PK_ThamSo PRIMARY KEY,
    GiaTri    INT           NOT NULL,
    MoTa      NVARCHAR(200) NULL
);

CREATE TABLE DauSach (
    MaDauSach  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DauSach PRIMARY KEY,
    TieuDe     NVARCHAR(300) NOT NULL,
    MaLoai     VARCHAR(10)   NOT NULL CONSTRAINT FK_DauSach_Loai REFERENCES LoaiTaiLieu(MaLoai),
    SoTrang    INT           NOT NULL CONSTRAINT CK_DauSach_SoTrang CHECK (SoTrang > 0),
    DoMat      TINYINT       NOT NULL CONSTRAINT DF_DauSach_DoMat DEFAULT 0
                             CONSTRAINT CK_DauSach_DoMat CHECK (DoMat BETWEEN 0 AND 3),
    GiaBia     INT           NULL     CONSTRAINT CK_DauSach_GiaBia CHECK (GiaBia > 0)  -- NULL: không mua được ngoài
);

CREATE TABLE BanSach (
    MaDKCB     CHAR(10)      NOT NULL CONSTRAINT PK_BanSach PRIMARY KEY
                             CONSTRAINT CK_BanSach_MaDKCB CHECK (MaDKCB LIKE 'DK[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    MaDauSach  INT           NOT NULL CONSTRAINT FK_BanSach_DauSach REFERENCES DauSach(MaDauSach),
    TrangThai  VARCHAR(10)   NOT NULL CONSTRAINT DF_BanSach_TrangThai DEFAULT 'TREN_GIA'
                             CONSTRAINT CK_BanSach_TrangThai CHECK (TrangThai IN ('TREN_GIA','DANG_MUON','MAT','HONG')),
    GhiChu     NVARCHAR(200) NULL
);

CREATE TABLE BanDoc (
    MaBanDoc      INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BanDoc PRIMARY KEY,
    LoaiBanDoc    CHAR(2)       NOT NULL CONSTRAINT CK_BanDoc_Loai CHECK (LoaiBanDoc IN ('HV','CB')),
    SoThe         VARCHAR(20)   NOT NULL CONSTRAINT UQ_BanDoc_SoThe UNIQUE,
    HoTen         NVARCHAR(100) NOT NULL,
    NgaySinh      DATE          NULL,
    CapBac        NVARCHAR(50)  NULL,
    ChucVu        NVARCHAR(100) NOT NULL,          -- học viên ghi "Học viên"
    Lop           NVARCHAR(50)  NULL,
    NgayCapThe    DATE          NOT NULL CONSTRAINT DF_BanDoc_NgayCap DEFAULT CAST(GETDATE() AS DATE),
    TrangThaiThe  VARCHAR(10)   NOT NULL CONSTRAINT DF_BanDoc_TrangThai DEFAULT 'HOAT_DONG'
                                CONSTRAINT CK_BanDoc_TrangThai CHECK (TrangThaiThe IN ('HOAT_DONG','KHOA')),
    CONSTRAINT CK_BanDoc_Lop CHECK ((LoaiBanDoc = 'HV' AND Lop IS NOT NULL) OR (LoaiBanDoc = 'CB' AND Lop IS NULL))
);

CREATE TABLE NhanVien (
    MaNV          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_NhanVien PRIMARY KEY,
    HoTen         NVARCHAR(100)  NOT NULL,
    TenDangNhap   VARCHAR(50)    NOT NULL CONSTRAINT UQ_NhanVien_TenDN UNIQUE,
    MatKhau       NVARCHAR(100)  NOT NULL,   -- lưu dạng chữ thường (bài tập), không băm
    VaiTro        VARCHAR(10)    NOT NULL CONSTRAINT CK_NhanVien_VaiTro CHECK (VaiTro IN ('QUAN_TRI','LUU_THONG')),
    TrangThai     VARCHAR(10)    NOT NULL CONSTRAINT DF_NhanVien_TrangThai DEFAULT 'DANG_LAM'
                                 CONSTRAINT CK_NhanVien_TrangThai CHECK (TrangThai IN ('DANG_LAM','NGHI'))
);

CREATE TABLE PhieuMuon (
    MaPhieuMuon       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PhieuMuon PRIMARY KEY,
    MaBanDoc          INT           NOT NULL CONSTRAINT FK_PM_BanDoc REFERENCES BanDoc(MaBanDoc),
    NgayMuon          DATE          NOT NULL,
    MaNVLap           INT           NOT NULL CONSTRAINT FK_PM_NVLap REFERENCES NhanVien(MaNV),
    VuotHanMuc        BIT           NOT NULL CONSTRAINT DF_PM_Vuot DEFAULT 0,
    MaNVXacNhanVuot   INT           NULL     CONSTRAINT FK_PM_NVXacNhan REFERENCES NhanVien(MaNV),
    GhiChu            NVARCHAR(200) NULL,
    CONSTRAINT CK_PM_Vuot CHECK ((VuotHanMuc = 1 AND MaNVXacNhanVuot IS NOT NULL)
                              OR (VuotHanMuc = 0 AND MaNVXacNhanVuot IS NULL))
);

CREATE TABLE ChiTietMuon (
    MaPhieuMuon     INT          NOT NULL CONSTRAINT FK_CTM_PhieuMuon REFERENCES PhieuMuon(MaPhieuMuon),
    MaDKCB          CHAR(10)     NOT NULL CONSTRAINT FK_CTM_BanSach REFERENCES BanSach(MaDKCB),
    HanTra          DATE         NOT NULL,          -- luôn là hạn hiện hành
    NgayTra         DATE         NULL,
    MaNVNhanTra     INT          NULL     CONSTRAINT FK_CTM_NVNhanTra REFERENCES NhanVien(MaNV),
    TinhTrangTra    VARCHAR(12)  NULL     CONSTRAINT CK_CTM_TinhTrang
                                 CHECK (TinhTrangTra IN ('BINH_THUONG','HONG_TRANG','HONG_BIA','MAT')),
    TienPhatQuaHan  INT          NOT NULL CONSTRAINT DF_CTM_TienPhat DEFAULT 0 CONSTRAINT CK_CTM_TienPhat CHECK (TienPhatQuaHan >= 0),
    DaNopPhat       BIT          NOT NULL CONSTRAINT DF_CTM_DaNop DEFAULT 0,
    NgayNopPhat     DATE         NULL,              -- ai thu, ngày thu (sp_NopTien); NULL: chưa nộp hoặc phạt 0đ
    MaNVThuPhat     INT          NULL     CONSTRAINT FK_CTM_NVThuPhat REFERENCES NhanVien(MaNV),
    CONSTRAINT PK_ChiTietMuon PRIMARY KEY (MaPhieuMuon, MaDKCB),
    -- ba cột trả cùng NULL hoặc cùng có giá trị
    CONSTRAINT CK_CTM_BaCotTra CHECK (
        (NgayTra IS NULL AND TinhTrangTra IS NULL AND MaNVNhanTra IS NULL)
     OR (NgayTra IS NOT NULL AND TinhTrangTra IS NOT NULL AND MaNVNhanTra IS NOT NULL))
);
-- Mỗi cuốn chỉ có một lượt mượn đang mở: chặn hai quầy cho mượn trùng
CREATE UNIQUE INDEX UX_CTM_MotLuotMo ON ChiTietMuon(MaDKCB) WHERE NgayTra IS NULL;

CREATE TABLE GiaHan (
    MaGiaHan     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_GiaHan PRIMARY KEY,
    MaPhieuMuon  INT       NOT NULL,
    MaDKCB       CHAR(10)  NOT NULL,
    NgayGiaHan   DATE      NOT NULL,
    HanCu        DATE      NOT NULL,
    HanMoi       DATE      NOT NULL,
    MaNV         INT       NOT NULL CONSTRAINT FK_GH_NV REFERENCES NhanVien(MaNV),
    CONSTRAINT FK_GH_CTM FOREIGN KEY (MaPhieuMuon, MaDKCB) REFERENCES ChiTietMuon(MaPhieuMuon, MaDKCB),
    CONSTRAINT CK_GH_Han CHECK (HanMoi > HanCu)
);

CREATE TABLE BienBanDenBu (
    MaBienBan       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BienBanDenBu PRIMARY KEY,
    MaPhieuMuon     INT            NOT NULL,
    MaDKCB          CHAR(10)       NOT NULL,
    NgayLap         DATE           NOT NULL,
    LoaiSuCo        VARCHAR(12)    NOT NULL CONSTRAINT CK_BB_LoaiSuCo CHECK (LoaiSuCo IN ('MAT','HONG_TRANG','HONG_BIA')),
    SoTrangHong     INT            NULL,
    HinhThucDen     VARCHAR(14)    NOT NULL CONSTRAINT CK_BB_HinhThuc CHECK (HinhThucDen IN ('THEO_TRANG','GIA_BIA_X5','SACH_THAY_THE')),
    SoTienDen       INT            NOT NULL CONSTRAINT CK_BB_SoTien CHECK (SoTienDen >= 0),
    MaDKCBThayThe   CHAR(10)       NULL     CONSTRAINT FK_BB_ThayThe REFERENCES BanSach(MaDKCB),
    DaNopDen        BIT            NOT NULL CONSTRAINT DF_BB_DaNop DEFAULT 0,
    NgayNopDen      DATE           NULL,            -- ngày nộp tiền đền hoặc nhận sách đền
    MaNVThuDen      INT            NULL     CONSTRAINT FK_BB_NVThuDen REFERENCES NhanVien(MaNV),
    NoiDungKyLuat   NVARCHAR(500)  NULL,
    MaNV            INT            NOT NULL CONSTRAINT FK_BB_NV REFERENCES NhanVien(MaNV),
    CONSTRAINT FK_BB_CTM FOREIGN KEY (MaPhieuMuon, MaDKCB) REFERENCES ChiTietMuon(MaPhieuMuon, MaDKCB),
    CONSTRAINT UQ_BB_LuotMuon UNIQUE (MaPhieuMuon, MaDKCB),
    CONSTRAINT CK_BB_DenSach CHECK (HinhThucDen <> 'SACH_THAY_THE' OR SoTienDen = 0),
    CONSTRAINT CK_BB_SoTrang CHECK ((LoaiSuCo = 'HONG_TRANG' AND SoTrangHong > 0)
                                 OR (LoaiSuCo <> 'HONG_TRANG' AND SoTrangHong IS NULL)),
    CONSTRAINT CK_BB_HongTrang CHECK (LoaiSuCo <> 'HONG_TRANG' OR HinhThucDen = 'THEO_TRANG'),
    CONSTRAINT CK_BB_HongBia   CHECK (LoaiSuCo <> 'HONG_BIA'   OR HinhThucDen = 'SACH_THAY_THE'),
    CONSTRAINT CK_BB_ThayThe   CHECK (MaDKCBThayThe IS NULL OR HinhThucDen = 'SACH_THAY_THE')
);
CREATE UNIQUE INDEX UX_BB_ThayThe ON BienBanDenBu(MaDKCBThayThe) WHERE MaDKCBThayThe IS NOT NULL;

-- Chỉ mục phục vụ tra cứu tại quầy
CREATE INDEX IX_CTM_HanTra   ON ChiTietMuon(HanTra) WHERE NgayTra IS NULL;
CREATE INDEX IX_PM_BanDoc    ON PhieuMuon(MaBanDoc, NgayMuon);
CREATE INDEX IX_BanSach_Dau  ON BanSach(MaDauSach, TrangThai);
GO

/* Sinh mã ĐKCB cho sách đền; cuối phần dữ liệu mẫu đặt lại = mã lớn nhất + 1 */
CREATE SEQUENCE seq_MaDKCB AS INT START WITH 1000 INCREMENT BY 1;
GO

/* R2: bản ghi bản sách không bao giờ bị xóa */
CREATE TRIGGER trg_BanSach_CamXoa ON BanSach INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 50012, N'Không được xóa bản sách (mã ĐKCB không cấp lại, bản ghi không xóa).', 1;
END
GO

/* ============================ 2. VIEW ============================ */

/* Thông tin một cuốn sách để client kiểm tra (trên giá, mật, loại, chính sách) */
CREATE VIEW v_BanSachChiTiet AS
SELECT b.MaDKCB, b.TrangThai, d.MaDauSach, d.TieuDe, d.MaLoai, l.TenLoai,
       l.MaChinhSach, d.DoMat, d.SoTrang, d.GiaBia
FROM BanSach b
JOIN DauSach d     ON d.MaDauSach = b.MaDauSach
JOIN LoaiTaiLieu l ON l.MaLoai = d.MaLoai;
GO

/* Các lượt mượn đang mở (chưa trả), kèm số lần đã gia hạn */
CREATE VIEW v_SachDangMuon AS
SELECT c.MaPhieuMuon, c.MaDKCB, p.MaBanDoc, bd.SoThe, bd.HoTen, bd.LoaiBanDoc,
       p.NgayMuon, c.HanTra, d.MaDauSach, d.TieuDe, d.MaLoai, l.MaChinhSach,
       d.DoMat, d.SoTrang, d.GiaBia,
       (SELECT COUNT(*) FROM GiaHan g WHERE g.MaPhieuMuon = c.MaPhieuMuon AND g.MaDKCB = c.MaDKCB) AS SoLanGiaHan
FROM ChiTietMuon c
JOIN PhieuMuon p   ON p.MaPhieuMuon = c.MaPhieuMuon
JOIN BanDoc bd     ON bd.MaBanDoc = p.MaBanDoc
JOIN BanSach b     ON b.MaDKCB = c.MaDKCB
JOIN DauSach d     ON d.MaDauSach = b.MaDauSach
JOIN LoaiTaiLieu l ON l.MaLoai = d.MaLoai
WHERE c.NgayTra IS NULL;
GO

/* Lượt đang mở đã quá hạn tính đến hôm nay */
CREATE VIEW v_QuaHan AS
SELECT s.*, DATEDIFF(DAY, s.HanTra, CAST(GETDATE() AS DATE)) AS SoNgayTre
FROM v_SachDangMuon s
WHERE s.HanTra < CAST(GETDATE() AS DATE);
GO

/* Từng khoản nợ chưa xong (R17): phạt chưa nộp, tiền đền chưa nộp, chờ mang sách đền */
CREATE VIEW v_KhoanNo AS
SELECT p.MaBanDoc, 'PHAT' AS LoaiKhoan, c.MaPhieuMuon, c.MaDKCB, CAST(NULL AS INT) AS MaBienBan,
       c.TienPhatQuaHan AS SoTien, c.NgayTra AS Ngay, CAST(NULL AS VARCHAR(12)) AS LoaiSuCo
FROM ChiTietMuon c JOIN PhieuMuon p ON p.MaPhieuMuon = c.MaPhieuMuon
WHERE c.TienPhatQuaHan > 0 AND c.DaNopPhat = 0
UNION ALL
SELECT p.MaBanDoc, 'DEN', bb.MaPhieuMuon, bb.MaDKCB, bb.MaBienBan,
       bb.SoTienDen, bb.NgayLap, bb.LoaiSuCo
FROM BienBanDenBu bb JOIN PhieuMuon p ON p.MaPhieuMuon = bb.MaPhieuMuon
WHERE bb.HinhThucDen <> 'SACH_THAY_THE' AND bb.DaNopDen = 0
UNION ALL
SELECT p.MaBanDoc, 'CHO_SACH', bb.MaPhieuMuon, bb.MaDKCB, bb.MaBienBan,
       0, bb.NgayLap, bb.LoaiSuCo
FROM BienBanDenBu bb JOIN PhieuMuon p ON p.MaPhieuMuon = bb.MaPhieuMuon
WHERE bb.HinhThucDen = 'SACH_THAY_THE' AND bb.MaDKCBThayThe IS NULL;
GO

CREATE VIEW v_BanDocConNo AS
SELECT MaBanDoc, SUM(SoTien) AS TongTien, COUNT(*) AS SoKhoan,
       SUM(CASE WHEN LoaiKhoan = 'CHO_SACH' THEN 1 ELSE 0 END) AS SoSachChoDen
FROM v_KhoanNo
GROUP BY MaBanDoc;
GO

/* Biên bản đang chờ bạn đọc mang sách đền (mất hoặc hỏng bìa) */
CREATE VIEW v_BienBanChoSach AS
SELECT bb.MaBienBan, bb.NgayLap, bb.LoaiSuCo, bb.MaDKCB AS MaDKCBCu,
       d.MaDauSach, d.TieuDe, bd.MaBanDoc, bd.SoThe, bd.HoTen
FROM BienBanDenBu bb
JOIN PhieuMuon p ON p.MaPhieuMuon = bb.MaPhieuMuon
JOIN BanDoc bd   ON bd.MaBanDoc = p.MaBanDoc
JOIN BanSach b   ON b.MaDKCB = bb.MaDKCB
JOIN DauSach d   ON d.MaDauSach = b.MaDauSach
WHERE bb.HinhThucDen = 'SACH_THAY_THE' AND bb.MaDKCBThayThe IS NULL;
GO

/* ====================== 3. KIỂU BẢNG CHO THAM SỐ ====================== */

CREATE TYPE tt_SachMuon AS TABLE (
    MaDKCB  CHAR(10) NOT NULL PRIMARY KEY,
    HanTra  DATE     NOT NULL          -- client đã tính
);
CREATE TYPE tt_KhoanNop AS TABLE (
    LoaiKhoan    VARCHAR(4) NOT NULL,  -- 'PHAT' hoặc 'DEN'
    MaPhieuMuon  INT        NULL,
    MaDKCB       CHAR(10)   NULL,
    MaBienBan    INT        NULL
);
GO

/* ====================== 4. THỦ TỤC (mỗi thủ tục một giao tác) ======================
   Client đã kiểm tra quy tắc và tính tiền. Thủ tục chỉ ghi dữ liệu và
   kiểm tra những gì có thể thay đổi do quầy khác làm cùng lúc.          */

CREATE PROCEDURE sp_MuonSach
    @MaBanDoc         INT,
    @MaNVLap          INT,
    @DanhSach         tt_SachMuon READONLY,
    @VuotHanMuc       BIT = 0,
    @MaNVXacNhanVuot  INT = NULL,
    @GhiChu           NVARCHAR(200) = NULL,
    @Ngay             DATE = NULL,
    @MaPhieuMuon      INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    DECLARE @SoCuon INT = (SELECT COUNT(*) FROM @DanhSach);
    IF @SoCuon = 0 THROW 50018, N'Danh sách mượn trống.', 1;

    BEGIN TRAN;
        INSERT PhieuMuon (MaBanDoc, NgayMuon, MaNVLap, VuotHanMuc, MaNVXacNhanVuot, GhiChu)
        VALUES (@MaBanDoc, @Ngay, @MaNVLap, @VuotHanMuc, @MaNVXacNhanVuot, @GhiChu);
        SET @MaPhieuMuon = SCOPE_IDENTITY();

        -- Chỉ đổi trạng thái những cuốn còn trên giá; quầy khác vừa mượn thì số dòng thiếu
        UPDATE b SET TrangThai = 'DANG_MUON'
        FROM BanSach b JOIN @DanhSach d ON d.MaDKCB = b.MaDKCB
        WHERE b.TrangThai = 'TREN_GIA';

        IF @@ROWCOUNT <> @SoCuon
            THROW 50004, N'Có cuốn không còn trên giá (có thể quầy khác vừa cho mượn). Phiếu chưa được lưu.', 1;

        INSERT ChiTietMuon (MaPhieuMuon, MaDKCB, HanTra)
        SELECT @MaPhieuMuon, MaDKCB, HanTra FROM @DanhSach;
    COMMIT;
END
GO

CREATE PROCEDURE sp_GiaHan
    @MaPhieuMuon INT,
    @MaDKCB      CHAR(10),
    @HanMoi      DATE,          -- client đã tính
    @MaNV        INT,
    @Ngay        DATE = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    DECLARE @HanCu DATE;

    BEGIN TRAN;
        SELECT @HanCu = HanTra FROM ChiTietMuon WITH (UPDLOCK)
        WHERE MaPhieuMuon = @MaPhieuMuon AND MaDKCB = @MaDKCB AND NgayTra IS NULL;
        IF @HanCu IS NULL THROW 50007, N'Không có lượt mượn đang mở cho cuốn này.', 1;

        INSERT GiaHan (MaPhieuMuon, MaDKCB, NgayGiaHan, HanCu, HanMoi, MaNV)
        VALUES (@MaPhieuMuon, @MaDKCB, @Ngay, @HanCu, @HanMoi, @MaNV);

        UPDATE ChiTietMuon SET HanTra = @HanMoi
        WHERE MaPhieuMuon = @MaPhieuMuon AND MaDKCB = @MaDKCB;
    COMMIT;
END
GO

CREATE PROCEDURE sp_TraSach
    @MaDKCB        CHAR(10),
    @TinhTrang     VARCHAR(12),       -- BINH_THUONG | HONG_TRANG | HONG_BIA
    @TienPhat      INT,               -- client đã tính (R8)
    @SoTrangHong   INT = NULL,        -- chỉ HONG_TRANG
    @SoTienDen     INT = 0,           -- chỉ HONG_TRANG: SoTrangHong × 500 (R18)
    @MaNV          INT,
    @Ngay          DATE = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    IF @TinhTrang NOT IN ('BINH_THUONG','HONG_TRANG','HONG_BIA')
        THROW 50017, N'Tình trạng trả không hợp lệ.', 1;
    DECLARE @MaPhieuMuon INT;

    BEGIN TRAN;
        SELECT @MaPhieuMuon = MaPhieuMuon FROM ChiTietMuon WITH (UPDLOCK)
        WHERE MaDKCB = @MaDKCB AND NgayTra IS NULL;
        IF @MaPhieuMuon IS NULL THROW 50007, N'Cuốn này không có lượt mượn đang mở.', 1;

        UPDATE ChiTietMuon
        SET NgayTra = @Ngay, MaNVNhanTra = @MaNV, TinhTrangTra = @TinhTrang,
            TienPhatQuaHan = @TienPhat,
            DaNopPhat = CASE WHEN @TienPhat = 0 THEN 1 ELSE 0 END
        WHERE MaPhieuMuon = @MaPhieuMuon AND MaDKCB = @MaDKCB;

        UPDATE BanSach
        SET TrangThai = CASE WHEN @TinhTrang = 'HONG_BIA' THEN 'HONG' ELSE 'TREN_GIA' END
        WHERE MaDKCB = @MaDKCB;

        IF @TinhTrang = 'HONG_TRANG'
            INSERT BienBanDenBu (MaPhieuMuon, MaDKCB, NgayLap, LoaiSuCo, SoTrangHong, HinhThucDen, SoTienDen, MaNV)
            VALUES (@MaPhieuMuon, @MaDKCB, @Ngay, 'HONG_TRANG', @SoTrangHong, 'THEO_TRANG', @SoTienDen, @MaNV);
        ELSE IF @TinhTrang = 'HONG_BIA'
            INSERT BienBanDenBu (MaPhieuMuon, MaDKCB, NgayLap, LoaiSuCo, HinhThucDen, SoTienDen, MaNV)
            VALUES (@MaPhieuMuon, @MaDKCB, @Ngay, 'HONG_BIA', 'SACH_THAY_THE', 0, @MaNV);
    COMMIT;
END
GO

CREATE PROCEDURE sp_BaoMat
    @MaPhieuMuon    INT,
    @MaDKCB         CHAR(10),
    @TienPhat       INT,              -- phạt đến ngày báo mất (R11), client tính
    @HinhThucDen    VARCHAR(14),      -- THEO_TRANG | GIA_BIA_X5 | SACH_THAY_THE
    @SoTienDen      INT,              -- client tính (R9, R10); SACH_THAY_THE thì 0
    @NoiDungKyLuat  NVARCHAR(500) = NULL,
    @MaNV           INT,
    @Ngay           DATE = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));

    BEGIN TRAN;
        UPDATE ChiTietMuon
        SET NgayTra = @Ngay, MaNVNhanTra = @MaNV, TinhTrangTra = 'MAT',
            TienPhatQuaHan = @TienPhat,
            DaNopPhat = CASE WHEN @TienPhat = 0 THEN 1 ELSE 0 END
        WHERE MaPhieuMuon = @MaPhieuMuon AND MaDKCB = @MaDKCB AND NgayTra IS NULL;
        IF @@ROWCOUNT = 0 THROW 50007, N'Không có lượt mượn đang mở cho cuốn này.', 1;

        UPDATE BanSach SET TrangThai = 'MAT' WHERE MaDKCB = @MaDKCB;

        INSERT BienBanDenBu (MaPhieuMuon, MaDKCB, NgayLap, LoaiSuCo, HinhThucDen, SoTienDen, NoiDungKyLuat, MaNV)
        VALUES (@MaPhieuMuon, @MaDKCB, @Ngay, 'MAT', @HinhThucDen, @SoTienDen, @NoiDungKyLuat, @MaNV);
    COMMIT;
END
GO

CREATE PROCEDURE sp_NopTien
    @DanhSach tt_KhoanNop READONLY,
    @MaNV     INT,                    -- nhân viên thu tiền, để đối soát cuối ngày
    @Ngay     DATE = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    DECLARE @SoDong INT;
    BEGIN TRAN;
        -- Chỉ khoản chưa nộp: không ghi đè ngày và người thu đã có
        UPDATE c SET DaNopPhat = 1, NgayNopPhat = @Ngay, MaNVThuPhat = @MaNV
        FROM ChiTietMuon c
        JOIN @DanhSach d ON d.LoaiKhoan = 'PHAT' AND d.MaPhieuMuon = c.MaPhieuMuon AND d.MaDKCB = c.MaDKCB
        WHERE c.DaNopPhat = 0;
        SET @SoDong = @@ROWCOUNT;

        UPDATE bb SET DaNopDen = 1, NgayNopDen = @Ngay, MaNVThuDen = @MaNV
        FROM BienBanDenBu bb
        JOIN @DanhSach d ON d.LoaiKhoan = 'DEN' AND d.MaBienBan = bb.MaBienBan
        WHERE bb.HinhThucDen <> 'SACH_THAY_THE' AND bb.DaNopDen = 0;
        SET @SoDong += @@ROWCOUNT;

        -- Thiếu dòng = có khoản quầy khác vừa thu (hoặc không còn nợ): hủy cả lần thu, tránh thu tiền hai lần
        IF @SoDong <> (SELECT COUNT(*) FROM @DanhSach)
            THROW 50019, N'Có khoản đã được nộp ở quầy khác hoặc không còn nợ. Chưa thu tiền, hãy tải lại danh sách khoản nợ.', 1;
    COMMIT;
END
GO

CREATE PROCEDURE sp_NhanSachDen
    @MaBienBan  INT,
    @MaNV       INT,
    @GhiChu     NVARCHAR(200) = NULL,
    @Ngay       DATE = NULL,
    @MaDKCBMoi  CHAR(10) OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS DATE));
    DECLARE @MaDauSach INT;

    BEGIN TRAN;
        SELECT @MaDauSach = b.MaDauSach
        FROM BienBanDenBu bb WITH (UPDLOCK)
        JOIN BanSach b ON b.MaDKCB = bb.MaDKCB
        WHERE bb.MaBienBan = @MaBienBan AND bb.HinhThucDen = 'SACH_THAY_THE' AND bb.MaDKCBThayThe IS NULL;
        IF @MaDauSach IS NULL THROW 50011, N'Biên bản không ở trạng thái chờ sách đền.', 1;

        SET @MaDKCBMoi = 'DK' + RIGHT('00000000' + CAST(NEXT VALUE FOR seq_MaDKCB AS VARCHAR(8)), 8);

        INSERT BanSach (MaDKCB, MaDauSach, TrangThai, GhiChu)
        VALUES (@MaDKCBMoi, @MaDauSach, 'TREN_GIA', ISNULL(@GhiChu, N'Sách đền, biên bản ' + CAST(@MaBienBan AS NVARCHAR(10))));

        UPDATE BienBanDenBu SET MaDKCBThayThe = @MaDKCBMoi, DaNopDen = 1,
               NgayNopDen = @Ngay, MaNVThuDen = @MaNV
        WHERE MaBienBan = @MaBienBan;
    COMMIT;
END
GO

/* Đăng nhập: trả về thông tin nhân viên nếu đúng tên và mật khẩu */
CREATE PROCEDURE sp_DangNhap
    @TenDangNhap VARCHAR(50),
    @MatKhau     NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaNV, HoTen, VaiTro
    FROM NhanVien
    WHERE TenDangNhap = @TenDangNhap
      AND MatKhau = @MatKhau COLLATE Vietnamese_CS_AS   -- phân biệt hoa/thường (CSDL mặc định CI)
      AND TrangThai = 'DANG_LAM';
END
GO

/* ============================ 5. PHÂN QUYỀN ============================ */
CREATE ROLE r_LuuThong;
CREATE ROLE r_QuanTri;
ALTER ROLE r_LuuThong ADD MEMBER r_QuanTri;

GRANT SELECT ON ChinhSachMuon TO r_LuuThong;
GRANT SELECT ON LoaiTaiLieu   TO r_LuuThong;
GRANT SELECT ON ThamSo        TO r_LuuThong;
GRANT SELECT ON BanDoc        TO r_LuuThong;
GRANT SELECT ON v_BanSachChiTiet TO r_LuuThong;
GRANT SELECT ON v_SachDangMuon   TO r_LuuThong;
GRANT SELECT ON v_QuaHan         TO r_LuuThong;
GRANT SELECT ON v_KhoanNo        TO r_LuuThong;
GRANT SELECT ON v_BanDocConNo    TO r_LuuThong;
GRANT SELECT ON v_BienBanChoSach TO r_LuuThong;
GRANT EXECUTE ON TYPE::tt_SachMuon TO r_LuuThong;
GRANT EXECUTE ON TYPE::tt_KhoanNop TO r_LuuThong;
GRANT EXECUTE ON sp_MuonSach    TO r_LuuThong;
GRANT EXECUTE ON sp_GiaHan      TO r_LuuThong;
GRANT EXECUTE ON sp_TraSach     TO r_LuuThong;
GRANT EXECUTE ON sp_BaoMat      TO r_LuuThong;
GRANT EXECUTE ON sp_NopTien     TO r_LuuThong;
GRANT EXECUTE ON sp_NhanSachDen TO r_LuuThong;
GRANT EXECUTE ON sp_DangNhap    TO r_LuuThong;
GRANT UPDATE (TrangThaiThe) ON BanDoc TO r_LuuThong;   -- khóa/mở thẻ
GRANT SELECT, INSERT, UPDATE ON ChinhSachMuon TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON ThamSo        TO r_QuanTri;
GRANT SELECT, INSERT, UPDATE ON NhanVien      TO r_QuanTri;
GO

/* ============================ 6. DỮ LIỆU ============================ */

INSERT ChinhSachMuon VALUES
 ('GT',   N'Giáo trình (cả sách mật)', 6, 30,  500, 1000),
 ('KHAC', N'Tài liệu khác',            1, 30, 1000, 2000);

INSERT LoaiTaiLieu VALUES
 ('SACH',  N'Sách',                     'KHAC'),
 ('GTDH',  N'Giáo trình đại học',       'GT'),
 ('GTSDH', N'Giáo trình sau đại học',   'GT'),
 ('LATS',  N'Luận án tiến sĩ',          'KHAC'),
 ('LVCH',  N'Luận văn cao học',         'KHAC'),
 ('DOAN',  N'Đồ án',                    'KHAC');

INSERT ThamSo VALUES
 ('HAN_MUC_MUON',   20,  N'Số cuốn đang mượn tối đa (R7)'),
 ('SO_LAN_GIA_HAN',  2,  N'Số lần gia hạn tối đa (R6)'),
 ('DEN_THEO_TRANG', 500, N'Tiền đền mỗi trang: mất sách, hỏng trang (R9, R10, R18)'),
 ('HE_SO_DEN',       5,  N'Hệ số nhân giá bìa khi mất sách (R10)');

/* Mật khẩu mẫu: 123456 */
INSERT NhanVien (HoTen, TenDangNhap, MatKhau, VaiTro) VALUES
 (N'Quản trị viên',      'quantri',  N'123456', 'QUAN_TRI'),
 (N'Nhân viên quầy 1',   'luuthong1', N'123456', 'LUU_THONG'),
 (N'Nhân viên quầy 2',   'luuthong2', N'123456', 'LUU_THONG');

INSERT BanDoc (LoaiBanDoc, SoThe, HoTen, NgaySinh, CapBac, ChucVu, Lop, NgayCapThe, TrangThaiThe) VALUES
 ('HV', 'HV2024001', N'Học viên A', '2004-05-10', N'Học viên', N'Học viên', N'CNTT-K20', '2024-09-01', 'HOAT_DONG'),
 ('HV', 'HV2024002', N'Học viên B', '2004-08-21', N'Học viên', N'Học viên', N'CNTT-K20', '2024-09-01', 'HOAT_DONG'),
 ('HV', 'HV2024003', N'Học viên C (thẻ khóa)', '2003-12-02', N'Học viên', N'Học viên', N'ĐTVT-K19', '2023-09-01', 'KHOA'),
 ('CB', 'CB0001',    N'Cán bộ D', '1985-03-15', N'Thiếu tá', N'Giảng viên', NULL, '2020-01-10', 'HOAT_DONG'),
 ('CB', 'CB0002',    N'Cán bộ E', '1990-07-30', N'Đại úy',  N'Trợ lý',     NULL, '2021-06-01', 'HOAT_DONG');

INSERT DauSach (TieuDe, MaLoai, SoTrang, DoMat, GiaBia) VALUES
 (N'Giáo trình Cơ sở dữ liệu',            'GTDH', 320, 0,  85000),
 (N'Giáo trình Mạng máy tính',            'GTDH', 280, 0,  NULL),
 (N'Lập trình C# căn bản',                'SACH', 450, 0,  80000),
 (N'Tài liệu nghiệp vụ (Mật)',            'SACH', 120, 1,  NULL),
 (N'Luận văn: Hệ thống quản lý kho',      'LVCH', 95,  0,  NULL),
 (N'Giáo trình Toán rời rạc (sau ĐH)',    'GTSDH',210, 0,  60000);

INSERT BanSach (MaDKCB, MaDauSach) VALUES
 ('DK00000001',1),('DK00000002',1),('DK00000003',1),
 ('DK00000004',2),('DK00000005',2),
 ('DK00000006',3),('DK00000007',3),('DK00000008',3),
 ('DK00000009',4),('DK00000010',4),
 ('DK00000011',5),
 ('DK00000012',6),('DK00000013',6);

/* Lượt mượn mẫu để thử: Học viên B đang giữ 1 giáo trình QUÁ HẠN 40 ngày (phạt 25.000đ khi trả hôm nay) */
DECLARE @Hom DATE = CAST(GETDATE() AS DATE), @pm INT;
INSERT PhieuMuon (MaBanDoc, NgayMuon, MaNVLap) VALUES (2, DATEADD(MONTH, -6, DATEADD(DAY, -40, @Hom)), 2);
SET @pm = SCOPE_IDENTITY();
INSERT ChiTietMuon (MaPhieuMuon, MaDKCB, HanTra) VALUES (@pm, 'DK00000004', DATEADD(DAY, -40, @Hom));
UPDATE BanSach SET TrangThai = 'DANG_MUON' WHERE MaDKCB = 'DK00000004';

/* Cán bộ D đang mượn 1 sách thường, còn hạn 10 ngày */
INSERT PhieuMuon (MaBanDoc, NgayMuon, MaNVLap) VALUES (4, DATEADD(DAY, -20, @Hom), 2);
SET @pm = SCOPE_IDENTITY();
INSERT ChiTietMuon (MaPhieuMuon, MaDKCB, HanTra) VALUES (@pm, 'DK00000006', DATEADD(MONTH, 1, DATEADD(DAY, -20, @Hom)));
UPDATE BanSach SET TrangThai = 'DANG_MUON' WHERE MaDKCB = 'DK00000006';
GO

/* Kiểm tra nhanh sau khi chạy */
SELECT 'BanSach' AS Bang, COUNT(*) AS SoDong FROM BanSach
UNION ALL SELECT 'BanDoc', COUNT(*) FROM BanDoc
UNION ALL SELECT 'DangMuon', COUNT(*) FROM v_SachDangMuon
UNION ALL SELECT 'QuaHan', COUNT(*) FROM v_QuaHan;
GO


/* =====================================================================
   DỮ LIỆU MẪU MỞ RỘNG cho CSDL QuanLyThuVien
   Phần dữ liệu mở rộng (chạy cùng file này).
   Ngày tháng tính tương đối theo ngày chạy (@Hom), nên quá hạn/còn hạn luôn đúng.
   Mã ĐKCB mẫu: DK00000101 trở đi. Mã đầu sách, bạn đọc từ 101; phiếu mượn từ 1001.
   ===================================================================== */
USE QuanLyThuVien;
GO
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM DauSach WHERE MaDauSach >= 101)
BEGIN
    RAISERROR(N'Dữ liệu mở rộng đã có. Chạy lại cả file QuanLyThuVien.sql để nạp lại.', 16, 1);
    SET NOEXEC ON;   -- bỏ qua phần còn lại của file
END
GO
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @Hom DATE = CAST(GETDATE() AS DATE);

/* ---------- Đầu sách: 150 ---------- */
SET IDENTITY_INSERT DauSach ON;
INSERT DauSach (MaDauSach, TieuDe, MaLoai, SoTrang, DoMat, GiaBia) VALUES
 (101, N'Giáo trình Cấu trúc dữ liệu và giải thuật', 'GTDH', 240, 0, 85000),
 (102, N'Giáo trình Lập trình hướng đối tượng', 'GTDH', 292, 0, NULL),
 (103, N'Giáo trình Hệ điều hành', 'GTDH', 480, 0, NULL),
 (104, N'Giáo trình Mạng máy tính nâng cao', 'GTDH', 492, 0, NULL),
 (105, N'Giáo trình Kiến trúc máy tính', 'GTDH', 228, 0, NULL),
 (106, N'Giáo trình Toán cao cấp A1', 'GTDH', 340, 0, NULL),
 (107, N'Giáo trình Toán cao cấp A2', 'GTDH', 356, 0, NULL),
 (108, N'Giáo trình Xác suất thống kê', 'GTDH', 352, 0, 56000),
 (109, N'Giáo trình Vật lý đại cương 1', 'GTDH', 324, 0, NULL),
 (110, N'Giáo trình Vật lý đại cương 2', 'GTDH', 192, 0, NULL),
 (111, N'Giáo trình Kỹ thuật điện tử số', 'GTDH', 396, 0, NULL),
 (112, N'Giáo trình Kỹ thuật vi xử lý', 'GTDH', 236, 0, 99000),
 (113, N'Giáo trình Lý thuyết mạch', 'GTDH', 380, 0, NULL),
 (114, N'Giáo trình Tín hiệu và hệ thống', 'GTDH', 468, 0, 106000),
 (115, N'Giáo trình Xử lý tín hiệu số', 'GTDH', 472, 0, NULL),
 (116, N'Giáo trình Thông tin vô tuyến', 'GTDH', 444, 0, 58000),
 (117, N'Giáo trình Kỹ thuật anten và truyền sóng', 'GTDH', 420, 0, NULL),
 (118, N'Giáo trình An toàn thông tin', 'GTDH', 240, 0, 103000),
 (119, N'Giáo trình Mật mã học cơ sở', 'GTDH', 456, 0, 77000),
 (120, N'Giáo trình Phân tích thiết kế hệ thống', 'GTDH', 336, 0, 115000),
 (121, N'Giáo trình Công nghệ phần mềm', 'GTDH', 384, 0, NULL),
 (122, N'Giáo trình Trí tuệ nhân tạo', 'GTDH', 316, 0, NULL),
 (123, N'Giáo trình Học máy', 'GTDH', 512, 0, 103000),
 (124, N'Giáo trình Lập trình Web', 'GTDH', 364, 0, NULL),
 (125, N'Giáo trình Lập trình C#', 'GTDH', 416, 0, NULL),
 (126, N'Giáo trình Lập trình Java', 'GTDH', 464, 0, NULL),
 (127, N'Giáo trình Kỹ thuật lập trình C', 'GTDH', 412, 0, NULL),
 (128, N'Giáo trình Toán rời rạc', 'GTDH', 408, 0, NULL),
 (129, N'Giáo trình Đại số tuyến tính', 'GTDH', 212, 0, NULL),
 (130, N'Giáo trình Giải tích số', 'GTDH', 228, 0, 69000),
 (131, N'Giáo trình Cơ học kỹ thuật', 'GTDH', 252, 0, NULL),
 (132, N'Giáo trình Vẽ kỹ thuật', 'GTDH', 180, 0, 102000),
 (133, N'Giáo trình Sức bền vật liệu', 'GTDH', 492, 0, NULL),
 (134, N'Giáo trình Nguyên lý máy', 'GTDH', 496, 0, 50000),
 (135, N'Giáo trình Triết học Mác - Lênin', 'GTDH', 504, 0, NULL),
 (136, N'Giáo trình Kinh tế chính trị Mác - Lênin', 'GTDH', 340, 0, 119000),
 (137, N'Giáo trình Chủ nghĩa xã hội khoa học', 'GTDH', 248, 0, NULL),
 (138, N'Giáo trình Tư tưởng Hồ Chí Minh', 'GTDH', 480, 0, 61000),
 (139, N'Giáo trình Lịch sử Đảng Cộng sản Việt Nam', 'GTDH', 220, 0, 98000),
 (140, N'Giáo trình Pháp luật đại cương', 'GTDH', 248, 0, 84000),
 (141, N'Giáo trình Tiếng Anh chuyên ngành kỹ thuật', 'GTDH', 376, 0, 64000),
 (142, N'Giáo trình Tiếng Anh cơ bản 1', 'GTDH', 372, 0, NULL),
 (143, N'Giáo trình Tiếng Anh cơ bản 2', 'GTDH', 216, 0, NULL),
 (144, N'Giáo trình Điều lệnh quản lý bộ đội', 'GTDH', 192, 0, 48000),
 (145, N'Giáo trình Kỹ thuật bắn súng bộ binh', 'GTDH', 344, 0, NULL),
 (146, N'Giáo trình Chiến thuật bộ binh', 'GTDH', 240, 0, NULL),
 (147, N'Giáo trình Bản đồ địa hình quân sự', 'GTDH', 256, 0, NULL),
 (148, N'Giáo trình Giáo dục thể chất', 'GTDH', 496, 0, NULL),
 (149, N'Giáo trình Phương pháp nghiên cứu khoa học', 'GTSDH', 332, 0, 68000),
 (150, N'Giáo trình Lý thuyết tối ưu', 'GTSDH', 208, 0, NULL),
 (151, N'Giáo trình Xử lý ảnh nâng cao', 'GTSDH', 324, 0, NULL),
 (152, N'Giáo trình Hệ thống phân tán', 'GTSDH', 380, 0, NULL),
 (153, N'Giáo trình Mạng nơ-ron và học sâu', 'GTSDH', 340, 0, NULL),
 (154, N'Giáo trình Lý thuyết thông tin', 'GTSDH', 324, 0, NULL),
 (155, N'Giáo trình Mật mã ứng dụng', 'GTSDH', 200, 0, NULL),
 (156, N'Giáo trình Điều khiển tự động nâng cao', 'GTSDH', 228, 0, 114000),
 (157, N'Giáo trình Triết học (sau đại học)', 'GTSDH', 256, 0, NULL),
 (158, N'Giáo trình Tiếng Anh học thuật', 'GTSDH', 204, 0, 93000),
 (159, N'Giáo trình Mô hình hóa và mô phỏng', 'GTSDH', 356, 0, 113000),
 (160, N'Giáo trình Cơ sở dữ liệu nâng cao', 'GTSDH', 204, 0, 101000),
 (161, N'Cơ sở dữ liệu: lý thuyết và thực hành', 'SACH', 240, 0, 184000),
 (162, N'SQL Server cho người mới bắt đầu', 'SACH', 216, 0, 104000),
 (163, N'Thiết kế cơ sở dữ liệu quan hệ', 'SACH', 212, 0, 166000),
 (164, N'Lập trình Windows Forms với C#', 'SACH', 304, 0, 56000),
 (165, N'Lập trình .NET căn bản', 'SACH', 480, 0, 193000),
 (166, N'Mẫu thiết kế phần mềm', 'SACH', 340, 0, 78000),
 (167, N'Kiểm thử phần mềm', 'SACH', 336, 0, 195000),
 (168, N'Quản lý dự án công nghệ thông tin', 'SACH', 392, 0, 221000),
 (169, N'Nhập môn mạng máy tính', 'SACH', 220, 0, 250000),
 (170, N'Bảo mật mạng doanh nghiệp', 'SACH', 564, 0, NULL),
 (171, N'Linux cho quản trị hệ thống', 'SACH', 484, 0, 234000),
 (172, N'Python cho khoa học dữ liệu', 'SACH', 636, 0, 130000),
 (173, N'Thuật toán và lập trình thi đấu', 'SACH', 184, 0, 124000),
 (174, N'Điện tử cơ bản qua thực hành', 'SACH', 384, 0, NULL),
 (175, N'Vi điều khiển STM32', 'SACH', 540, 0, 248000),
 (176, N'Hệ thống nhúng thời gian thực', 'SACH', 132, 0, NULL),
 (177, N'Kỹ thuật truyền số liệu', 'SACH', 140, 0, NULL),
 (178, N'Viễn thông số', 'SACH', 476, 0, 130000),
 (179, N'Lịch sử quân sự Việt Nam', 'SACH', 156, 0, 153000),
 (180, N'Nghệ thuật quân sự Việt Nam', 'SACH', 340, 0, 202000),
 (181, N'Các chiến dịch tiêu biểu trong kháng chiến', 'SACH', 240, 0, 225000),
 (182, N'Tuyển tập truyện ngắn Việt Nam hiện đại', 'SACH', 376, 0, 149000),
 (183, N'Kỹ năng viết báo cáo khoa học', 'SACH', 176, 0, 238000),
 (184, N'Kỹ năng thuyết trình', 'SACH', 408, 0, 227000),
 (185, N'Từ điển Anh - Việt kỹ thuật', 'SACH', 244, 0, 126000),
 (186, N'Từ điển thuật ngữ công nghệ thông tin', 'SACH', 140, 0, 188000),
 (187, N'Sổ tay toán học', 'SACH', 176, 0, NULL),
 (188, N'Sổ tay vật lý', 'SACH', 244, 0, NULL),
 (189, N'Bài tập Toán cao cấp', 'SACH', 480, 0, 202000),
 (190, N'Bài tập Xác suất thống kê', 'SACH', 552, 0, 198000),
 (191, N'Bài tập Cấu trúc dữ liệu', 'SACH', 544, 0, 148000),
 (192, N'Bài tập Lập trình C', 'SACH', 548, 0, 219000),
 (193, N'Đề thi Olympic Tin học sinh viên', 'SACH', 304, 0, NULL),
 (194, N'Văn hóa ứng xử trong quân đội', 'SACH', 524, 0, 115000),
 (195, N'Gương sáng bộ đội Cụ Hồ', 'SACH', 140, 0, 54000),
 (196, N'Sức khỏe và rèn luyện thể lực', 'SACH', 608, 0, 156000),
 (197, N'Tiếng Anh giao tiếp', 'SACH', 260, 0, 210000),
 (198, N'Luyện thi IELTS', 'SACH', 300, 0, NULL),
 (199, N'Ngữ pháp tiếng Anh thực hành', 'SACH', 388, 0, 137000),
 (200, N'Kinh tế học vĩ mô', 'SACH', 176, 0, NULL),
 (201, N'Tâm lý học quân sự', 'SACH', 600, 0, 64000),
 (202, N'Giáo dục quốc phòng và an ninh', 'SACH', 272, 0, 240000),
 (203, N'Trí tuệ nhân tạo: nền tảng và ứng dụng', 'SACH', 356, 0, 193000),
 (204, N'Điện toán đám mây', 'SACH', 324, 0, 145000),
 (205, N'Internet vạn vật', 'SACH', 588, 0, 190000),
 (206, N'Luận án: Nghiên cứu phát hiện xâm nhập mạng bằng học sâu', 'LATS', 178, 0, NULL),
 (207, N'Luận án: Tối ưu định tuyến trong mạng cảm biến không dây', 'LATS', 160, 0, NULL),
 (208, N'Luận án: Phát triển lược đồ chữ ký số an toàn', 'LATS', 158, 0, NULL),
 (209, N'Luận án: Nhận dạng mục tiêu trên ảnh radar', 'LATS', 140, 0, NULL),
 (210, N'Luận án: Điều khiển bền vững cho hệ phi tuyến', 'LATS', 206, 0, NULL),
 (211, N'Luận án: Nén ảnh dựa trên biến đổi wavelet', 'LATS', 144, 0, NULL),
 (212, N'Luận án: Phân tích mã độc bằng phương pháp tĩnh', 'LATS', 150, 0, NULL),
 (213, N'Luận án: Ước lượng kênh trong hệ thống MIMO', 'LATS', 186, 0, NULL),
 (214, N'Luận văn: Xây dựng hệ thống quản lý kho vật tư', 'LVCH', 78, 0, NULL),
 (215, N'Luận văn: Ứng dụng học máy dự báo hỏng hóc thiết bị', 'LVCH', 126, 0, NULL),
 (216, N'Luận văn: Hệ thống quản lý học viên', 'LVCH', 104, 0, NULL),
 (217, N'Luận văn: Phát hiện thư rác tiếng Việt', 'LVCH', 124, 0, NULL),
 (218, N'Luận văn: Giám sát mạng nội bộ', 'LVCH', 106, 0, NULL),
 (219, N'Luận văn: Nhận dạng biển số xe', 'LVCH', 94, 0, NULL),
 (220, N'Luận văn: Tối ưu truy vấn cơ sở dữ liệu lớn', 'LVCH', 104, 0, NULL),
 (221, N'Luận văn: Mã hóa dữ liệu trên thiết bị di động', 'LVCH', 102, 0, NULL),
 (222, N'Luận văn: Hệ thống điểm danh bằng khuôn mặt', 'LVCH', 74, 0, NULL),
 (223, N'Luận văn: Phân loại văn bản hành chính', 'LVCH', 116, 0, NULL),
 (224, N'Luận văn: Thiết kế bộ lọc số FIR', 'LVCH', 90, 0, NULL),
 (225, N'Luận văn: Quản lý trang thiết bị huấn luyện', 'LVCH', 88, 0, NULL),
 (226, N'Đồ án: Website quản lý thư viện', 'DOAN', 82, 0, NULL),
 (227, N'Đồ án: Ứng dụng đặt lịch phòng học', 'DOAN', 87, 0, NULL),
 (228, N'Đồ án: Hệ thống chấm công', 'DOAN', 57, 0, NULL),
 (229, N'Đồ án: Robot dò đường', 'DOAN', 55, 0, NULL),
 (230, N'Đồ án: Mạch đo nhiệt độ không dây', 'DOAN', 63, 0, NULL),
 (231, N'Đồ án: Phần mềm quản lý quân số', 'DOAN', 63, 0, NULL),
 (232, N'Đồ án: Trò chơi giáo dục trên Android', 'DOAN', 79, 0, NULL),
 (233, N'Đồ án: Chatbot hỏi đáp quy chế', 'DOAN', 63, 0, NULL),
 (234, N'Đồ án: Hệ thống camera giám sát', 'DOAN', 67, 0, NULL),
 (235, N'Đồ án: Quản lý bãi đỗ xe', 'DOAN', 53, 0, NULL),
 (236, N'Đồ án: Mạng LAN cho đơn vị', 'DOAN', 69, 0, NULL),
 (237, N'Đồ án: Ứng dụng học từ vựng', 'DOAN', 57, 0, NULL),
 (238, N'Đồ án: Hệ thống báo cháy', 'DOAN', 85, 0, NULL),
 (239, N'Đồ án: Quản lý điểm rèn luyện', 'DOAN', 45, 0, NULL),
 (240, N'Đồ án: Bộ điều khiển động cơ bước', 'DOAN', 83, 0, NULL),
 (241, N'Tài liệu nghiệp vụ chuyên ngành số 01 (Mật)', 'SACH', 244, 1, NULL),
 (242, N'Tài liệu nghiệp vụ chuyên ngành số 02 (Mật)', 'SACH', 188, 1, NULL),
 (243, N'Tài liệu nghiệp vụ chuyên ngành số 03 (Tối mật)', 'SACH', 216, 2, NULL),
 (244, N'Tài liệu huấn luyện chuyên sâu số 01 (Mật)', 'SACH', 212, 1, NULL),
 (245, N'Tài liệu huấn luyện chuyên sâu số 02 (Tối mật)', 'SACH', 124, 2, NULL),
 (246, N'Tài liệu tham khảo nội bộ số 01 (Tuyệt mật)', 'SACH', 218, 3, NULL),
 (247, N'Giáo trình chuyên ngành hạn chế số 01 (Mật)', 'GTDH', 120, 1, NULL),
 (248, N'Giáo trình chuyên ngành hạn chế số 02 (Tối mật)', 'GTDH', 108, 2, NULL),
 (249, N'Giáo trình chuyên ngành hạn chế số 03 (Mật)', 'GTSDH', 250, 1, NULL),
 (250, N'Tài liệu tổng kết chuyên đề số 01 (Tối mật)', 'SACH', 244, 2, NULL);
SET IDENTITY_INSERT DauSach OFF;

/* ---------- Bản sách: 758 (trạng thái cuối cùng) ---------- */
INSERT BanSach (MaDKCB, MaDauSach, TrangThai) VALUES
 ('DK00000101', 101, 'TREN_GIA'),
 ('DK00000102', 101, 'TREN_GIA'),
 ('DK00000103', 101, 'TREN_GIA'),
 ('DK00000104', 101, 'TREN_GIA'),
 ('DK00000105', 101, 'TREN_GIA'),
 ('DK00000106', 101, 'TREN_GIA'),
 ('DK00000107', 102, 'TREN_GIA'),
 ('DK00000108', 102, 'TREN_GIA'),
 ('DK00000109', 102, 'TREN_GIA'),
 ('DK00000110', 102, 'TREN_GIA'),
 ('DK00000111', 102, 'TREN_GIA'),
 ('DK00000112', 102, 'TREN_GIA'),
 ('DK00000113', 102, 'TREN_GIA'),
 ('DK00000114', 102, 'TREN_GIA'),
 ('DK00000115', 102, 'TREN_GIA'),
 ('DK00000116', 102, 'TREN_GIA'),
 ('DK00000117', 102, 'TREN_GIA'),
 ('DK00000118', 102, 'TREN_GIA'),
 ('DK00000119', 103, 'DANG_MUON'),
 ('DK00000120', 103, 'TREN_GIA'),
 ('DK00000121', 103, 'TREN_GIA'),
 ('DK00000122', 103, 'TREN_GIA'),
 ('DK00000123', 103, 'TREN_GIA'),
 ('DK00000124', 104, 'TREN_GIA'),
 ('DK00000125', 104, 'DANG_MUON'),
 ('DK00000126', 104, 'TREN_GIA'),
 ('DK00000127', 104, 'TREN_GIA'),
 ('DK00000128', 104, 'TREN_GIA'),
 ('DK00000129', 104, 'TREN_GIA'),
 ('DK00000130', 104, 'HONG'),
 ('DK00000131', 104, 'TREN_GIA'),
 ('DK00000132', 104, 'TREN_GIA'),
 ('DK00000133', 105, 'TREN_GIA'),
 ('DK00000134', 105, 'TREN_GIA'),
 ('DK00000135', 105, 'DANG_MUON'),
 ('DK00000136', 105, 'TREN_GIA'),
 ('DK00000137', 105, 'TREN_GIA'),
 ('DK00000138', 105, 'TREN_GIA'),
 ('DK00000139', 105, 'TREN_GIA'),
 ('DK00000140', 105, 'TREN_GIA'),
 ('DK00000141', 105, 'TREN_GIA'),
 ('DK00000142', 105, 'TREN_GIA'),
 ('DK00000143', 105, 'TREN_GIA'),
 ('DK00000144', 105, 'TREN_GIA'),
 ('DK00000145', 106, 'TREN_GIA'),
 ('DK00000146', 106, 'TREN_GIA'),
 ('DK00000147', 106, 'DANG_MUON'),
 ('DK00000148', 106, 'TREN_GIA'),
 ('DK00000149', 106, 'TREN_GIA'),
 ('DK00000150', 106, 'TREN_GIA'),
 ('DK00000151', 106, 'TREN_GIA'),
 ('DK00000152', 106, 'TREN_GIA'),
 ('DK00000153', 106, 'TREN_GIA'),
 ('DK00000154', 107, 'TREN_GIA'),
 ('DK00000155', 107, 'TREN_GIA'),
 ('DK00000156', 107, 'TREN_GIA'),
 ('DK00000157', 107, 'DANG_MUON'),
 ('DK00000158', 107, 'TREN_GIA'),
 ('DK00000159', 107, 'DANG_MUON'),
 ('DK00000160', 108, 'TREN_GIA'),
 ('DK00000161', 108, 'TREN_GIA'),
 ('DK00000162', 108, 'TREN_GIA'),
 ('DK00000163', 108, 'DANG_MUON'),
 ('DK00000164', 108, 'TREN_GIA'),
 ('DK00000165', 108, 'TREN_GIA'),
 ('DK00000166', 108, 'TREN_GIA'),
 ('DK00000167', 108, 'TREN_GIA'),
 ('DK00000168', 108, 'TREN_GIA'),
 ('DK00000169', 109, 'TREN_GIA'),
 ('DK00000170', 109, 'DANG_MUON'),
 ('DK00000171', 109, 'TREN_GIA'),
 ('DK00000172', 109, 'TREN_GIA'),
 ('DK00000173', 109, 'TREN_GIA'),
 ('DK00000174', 109, 'TREN_GIA'),
 ('DK00000175', 109, 'TREN_GIA'),
 ('DK00000176', 109, 'TREN_GIA'),
 ('DK00000177', 109, 'TREN_GIA'),
 ('DK00000178', 110, 'TREN_GIA'),
 ('DK00000179', 110, 'TREN_GIA'),
 ('DK00000180', 110, 'TREN_GIA'),
 ('DK00000181', 110, 'TREN_GIA'),
 ('DK00000182', 110, 'TREN_GIA'),
 ('DK00000183', 110, 'TREN_GIA'),
 ('DK00000184', 110, 'TREN_GIA'),
 ('DK00000185', 110, 'TREN_GIA'),
 ('DK00000186', 110, 'TREN_GIA'),
 ('DK00000187', 110, 'TREN_GIA'),
 ('DK00000188', 110, 'TREN_GIA'),
 ('DK00000189', 110, 'TREN_GIA'),
 ('DK00000190', 111, 'TREN_GIA'),
 ('DK00000191', 111, 'TREN_GIA'),
 ('DK00000192', 111, 'TREN_GIA'),
 ('DK00000193', 111, 'TREN_GIA'),
 ('DK00000194', 111, 'TREN_GIA'),
 ('DK00000195', 111, 'TREN_GIA'),
 ('DK00000196', 111, 'TREN_GIA'),
 ('DK00000197', 111, 'TREN_GIA'),
 ('DK00000198', 111, 'TREN_GIA'),
 ('DK00000199', 111, 'TREN_GIA'),
 ('DK00000200', 111, 'TREN_GIA'),
 ('DK00000201', 111, 'TREN_GIA'),
 ('DK00000202', 112, 'TREN_GIA'),
 ('DK00000203', 112, 'TREN_GIA'),
 ('DK00000204', 112, 'TREN_GIA'),
 ('DK00000205', 112, 'TREN_GIA'),
 ('DK00000206', 112, 'TREN_GIA'),
 ('DK00000207', 112, 'TREN_GIA'),
 ('DK00000208', 112, 'TREN_GIA'),
 ('DK00000209', 112, 'TREN_GIA'),
 ('DK00000210', 112, 'TREN_GIA'),
 ('DK00000211', 112, 'TREN_GIA'),
 ('DK00000212', 112, 'TREN_GIA'),
 ('DK00000213', 112, 'TREN_GIA'),
 ('DK00000214', 113, 'TREN_GIA'),
 ('DK00000215', 113, 'TREN_GIA'),
 ('DK00000216', 113, 'TREN_GIA'),
 ('DK00000217', 113, 'TREN_GIA'),
 ('DK00000218', 113, 'DANG_MUON'),
 ('DK00000219', 113, 'DANG_MUON'),
 ('DK00000220', 113, 'TREN_GIA'),
 ('DK00000221', 113, 'TREN_GIA'),
 ('DK00000222', 113, 'TREN_GIA'),
 ('DK00000223', 113, 'TREN_GIA'),
 ('DK00000224', 113, 'TREN_GIA'),
 ('DK00000225', 114, 'TREN_GIA'),
 ('DK00000226', 114, 'TREN_GIA'),
 ('DK00000227', 114, 'TREN_GIA'),
 ('DK00000228', 114, 'TREN_GIA'),
 ('DK00000229', 114, 'TREN_GIA'),
 ('DK00000230', 115, 'TREN_GIA'),
 ('DK00000231', 115, 'TREN_GIA'),
 ('DK00000232', 115, 'TREN_GIA'),
 ('DK00000233', 115, 'TREN_GIA'),
 ('DK00000234', 115, 'TREN_GIA'),
 ('DK00000235', 116, 'TREN_GIA'),
 ('DK00000236', 116, 'TREN_GIA'),
 ('DK00000237', 116, 'TREN_GIA'),
 ('DK00000238', 116, 'TREN_GIA'),
 ('DK00000239', 116, 'TREN_GIA'),
 ('DK00000240', 116, 'TREN_GIA'),
 ('DK00000241', 116, 'TREN_GIA'),
 ('DK00000242', 116, 'DANG_MUON'),
 ('DK00000243', 116, 'TREN_GIA'),
 ('DK00000244', 116, 'TREN_GIA'),
 ('DK00000245', 116, 'TREN_GIA'),
 ('DK00000246', 117, 'TREN_GIA'),
 ('DK00000247', 117, 'TREN_GIA'),
 ('DK00000248', 117, 'TREN_GIA'),
 ('DK00000249', 117, 'TREN_GIA'),
 ('DK00000250', 117, 'TREN_GIA'),
 ('DK00000251', 117, 'TREN_GIA'),
 ('DK00000252', 117, 'TREN_GIA'),
 ('DK00000253', 117, 'TREN_GIA'),
 ('DK00000254', 118, 'TREN_GIA'),
 ('DK00000255', 118, 'TREN_GIA'),
 ('DK00000256', 118, 'TREN_GIA'),
 ('DK00000257', 118, 'TREN_GIA'),
 ('DK00000258', 118, 'TREN_GIA'),
 ('DK00000259', 118, 'TREN_GIA'),
 ('DK00000260', 118, 'TREN_GIA'),
 ('DK00000261', 118, 'TREN_GIA'),
 ('DK00000262', 118, 'TREN_GIA'),
 ('DK00000263', 118, 'TREN_GIA'),
 ('DK00000264', 118, 'TREN_GIA'),
 ('DK00000265', 118, 'TREN_GIA'),
 ('DK00000266', 119, 'TREN_GIA'),
 ('DK00000267', 119, 'TREN_GIA'),
 ('DK00000268', 119, 'DANG_MUON'),
 ('DK00000269', 119, 'TREN_GIA'),
 ('DK00000270', 119, 'TREN_GIA'),
 ('DK00000271', 119, 'TREN_GIA'),
 ('DK00000272', 119, 'TREN_GIA'),
 ('DK00000273', 119, 'TREN_GIA'),
 ('DK00000274', 119, 'TREN_GIA'),
 ('DK00000275', 119, 'TREN_GIA'),
 ('DK00000276', 119, 'TREN_GIA'),
 ('DK00000277', 120, 'TREN_GIA'),
 ('DK00000278', 120, 'TREN_GIA'),
 ('DK00000279', 120, 'TREN_GIA'),
 ('DK00000280', 120, 'TREN_GIA'),
 ('DK00000281', 120, 'TREN_GIA'),
 ('DK00000282', 120, 'TREN_GIA'),
 ('DK00000283', 120, 'TREN_GIA'),
 ('DK00000284', 120, 'DANG_MUON'),
 ('DK00000285', 120, 'TREN_GIA'),
 ('DK00000286', 120, 'TREN_GIA'),
 ('DK00000287', 120, 'TREN_GIA'),
 ('DK00000288', 120, 'TREN_GIA'),
 ('DK00000289', 121, 'TREN_GIA'),
 ('DK00000290', 121, 'TREN_GIA'),
 ('DK00000291', 121, 'TREN_GIA'),
 ('DK00000292', 121, 'TREN_GIA'),
 ('DK00000293', 121, 'TREN_GIA'),
 ('DK00000294', 121, 'TREN_GIA'),
 ('DK00000295', 121, 'TREN_GIA'),
 ('DK00000296', 121, 'TREN_GIA'),
 ('DK00000297', 121, 'TREN_GIA'),
 ('DK00000298', 122, 'TREN_GIA'),
 ('DK00000299', 122, 'TREN_GIA'),
 ('DK00000300', 122, 'TREN_GIA');
INSERT BanSach (MaDKCB, MaDauSach, TrangThai) VALUES
 ('DK00000301', 122, 'TREN_GIA'),
 ('DK00000302', 122, 'TREN_GIA'),
 ('DK00000303', 122, 'TREN_GIA'),
 ('DK00000304', 122, 'TREN_GIA'),
 ('DK00000305', 123, 'TREN_GIA'),
 ('DK00000306', 123, 'TREN_GIA'),
 ('DK00000307', 123, 'TREN_GIA'),
 ('DK00000308', 123, 'TREN_GIA'),
 ('DK00000309', 123, 'TREN_GIA'),
 ('DK00000310', 123, 'TREN_GIA'),
 ('DK00000311', 123, 'TREN_GIA'),
 ('DK00000312', 123, 'TREN_GIA'),
 ('DK00000313', 123, 'TREN_GIA'),
 ('DK00000314', 123, 'TREN_GIA'),
 ('DK00000315', 123, 'DANG_MUON'),
 ('DK00000316', 123, 'TREN_GIA'),
 ('DK00000317', 124, 'TREN_GIA'),
 ('DK00000318', 124, 'TREN_GIA'),
 ('DK00000319', 124, 'TREN_GIA'),
 ('DK00000320', 124, 'TREN_GIA'),
 ('DK00000321', 124, 'TREN_GIA'),
 ('DK00000322', 124, 'DANG_MUON'),
 ('DK00000323', 124, 'TREN_GIA'),
 ('DK00000324', 124, 'TREN_GIA'),
 ('DK00000325', 124, 'TREN_GIA'),
 ('DK00000326', 124, 'TREN_GIA'),
 ('DK00000327', 124, 'TREN_GIA'),
 ('DK00000328', 124, 'TREN_GIA'),
 ('DK00000329', 125, 'TREN_GIA'),
 ('DK00000330', 125, 'TREN_GIA'),
 ('DK00000331', 125, 'TREN_GIA'),
 ('DK00000332', 125, 'TREN_GIA'),
 ('DK00000333', 125, 'TREN_GIA'),
 ('DK00000334', 125, 'TREN_GIA'),
 ('DK00000335', 125, 'TREN_GIA'),
 ('DK00000336', 125, 'TREN_GIA'),
 ('DK00000337', 125, 'DANG_MUON'),
 ('DK00000338', 125, 'TREN_GIA'),
 ('DK00000339', 125, 'TREN_GIA'),
 ('DK00000340', 126, 'TREN_GIA'),
 ('DK00000341', 126, 'TREN_GIA'),
 ('DK00000342', 126, 'TREN_GIA'),
 ('DK00000343', 126, 'TREN_GIA'),
 ('DK00000344', 126, 'TREN_GIA'),
 ('DK00000345', 126, 'TREN_GIA'),
 ('DK00000346', 126, 'TREN_GIA'),
 ('DK00000347', 126, 'TREN_GIA'),
 ('DK00000348', 126, 'TREN_GIA'),
 ('DK00000349', 126, 'TREN_GIA'),
 ('DK00000350', 127, 'TREN_GIA'),
 ('DK00000351', 127, 'TREN_GIA'),
 ('DK00000352', 127, 'TREN_GIA'),
 ('DK00000353', 127, 'TREN_GIA'),
 ('DK00000354', 127, 'TREN_GIA'),
 ('DK00000355', 127, 'TREN_GIA'),
 ('DK00000356', 127, 'TREN_GIA'),
 ('DK00000357', 127, 'TREN_GIA'),
 ('DK00000358', 127, 'TREN_GIA'),
 ('DK00000359', 128, 'TREN_GIA'),
 ('DK00000360', 128, 'TREN_GIA'),
 ('DK00000361', 128, 'TREN_GIA'),
 ('DK00000362', 128, 'TREN_GIA'),
 ('DK00000363', 128, 'TREN_GIA'),
 ('DK00000364', 128, 'TREN_GIA'),
 ('DK00000365', 128, 'TREN_GIA'),
 ('DK00000366', 128, 'TREN_GIA'),
 ('DK00000367', 128, 'TREN_GIA'),
 ('DK00000368', 128, 'TREN_GIA'),
 ('DK00000369', 128, 'TREN_GIA'),
 ('DK00000370', 128, 'TREN_GIA'),
 ('DK00000371', 129, 'TREN_GIA'),
 ('DK00000372', 129, 'TREN_GIA'),
 ('DK00000373', 129, 'TREN_GIA'),
 ('DK00000374', 129, 'TREN_GIA'),
 ('DK00000375', 129, 'TREN_GIA'),
 ('DK00000376', 129, 'TREN_GIA'),
 ('DK00000377', 129, 'TREN_GIA'),
 ('DK00000378', 129, 'TREN_GIA'),
 ('DK00000379', 129, 'TREN_GIA'),
 ('DK00000380', 129, 'TREN_GIA'),
 ('DK00000381', 130, 'TREN_GIA'),
 ('DK00000382', 130, 'TREN_GIA'),
 ('DK00000383', 130, 'TREN_GIA'),
 ('DK00000384', 130, 'TREN_GIA'),
 ('DK00000385', 130, 'DANG_MUON'),
 ('DK00000386', 130, 'TREN_GIA'),
 ('DK00000387', 130, 'TREN_GIA'),
 ('DK00000388', 130, 'TREN_GIA'),
 ('DK00000389', 130, 'HONG'),
 ('DK00000390', 130, 'TREN_GIA'),
 ('DK00000391', 130, 'TREN_GIA'),
 ('DK00000392', 131, 'DANG_MUON'),
 ('DK00000393', 131, 'TREN_GIA'),
 ('DK00000394', 131, 'TREN_GIA'),
 ('DK00000395', 131, 'TREN_GIA'),
 ('DK00000396', 131, 'TREN_GIA'),
 ('DK00000397', 131, 'TREN_GIA'),
 ('DK00000398', 132, 'TREN_GIA'),
 ('DK00000399', 132, 'TREN_GIA'),
 ('DK00000400', 132, 'TREN_GIA'),
 ('DK00000401', 132, 'TREN_GIA'),
 ('DK00000402', 132, 'TREN_GIA'),
 ('DK00000403', 132, 'TREN_GIA'),
 ('DK00000404', 133, 'TREN_GIA'),
 ('DK00000405', 133, 'TREN_GIA'),
 ('DK00000406', 133, 'TREN_GIA'),
 ('DK00000407', 133, 'TREN_GIA'),
 ('DK00000408', 133, 'DANG_MUON'),
 ('DK00000409', 133, 'TREN_GIA'),
 ('DK00000410', 134, 'TREN_GIA'),
 ('DK00000411', 134, 'TREN_GIA'),
 ('DK00000412', 134, 'TREN_GIA'),
 ('DK00000413', 134, 'TREN_GIA'),
 ('DK00000414', 134, 'TREN_GIA'),
 ('DK00000415', 134, 'TREN_GIA'),
 ('DK00000416', 134, 'TREN_GIA'),
 ('DK00000417', 134, 'TREN_GIA'),
 ('DK00000418', 134, 'TREN_GIA'),
 ('DK00000419', 135, 'TREN_GIA'),
 ('DK00000420', 135, 'TREN_GIA'),
 ('DK00000421', 135, 'TREN_GIA'),
 ('DK00000422', 135, 'TREN_GIA'),
 ('DK00000423', 135, 'TREN_GIA'),
 ('DK00000424', 136, 'TREN_GIA'),
 ('DK00000425', 136, 'TREN_GIA'),
 ('DK00000426', 136, 'TREN_GIA'),
 ('DK00000427', 136, 'TREN_GIA'),
 ('DK00000428', 136, 'TREN_GIA'),
 ('DK00000429', 136, 'TREN_GIA'),
 ('DK00000430', 136, 'TREN_GIA'),
 ('DK00000431', 136, 'DANG_MUON'),
 ('DK00000432', 136, 'TREN_GIA'),
 ('DK00000433', 136, 'TREN_GIA'),
 ('DK00000434', 136, 'TREN_GIA'),
 ('DK00000435', 136, 'TREN_GIA'),
 ('DK00000436', 137, 'TREN_GIA'),
 ('DK00000437', 137, 'TREN_GIA'),
 ('DK00000438', 137, 'DANG_MUON'),
 ('DK00000439', 137, 'TREN_GIA'),
 ('DK00000440', 137, 'DANG_MUON'),
 ('DK00000441', 137, 'TREN_GIA'),
 ('DK00000442', 137, 'TREN_GIA'),
 ('DK00000443', 137, 'TREN_GIA'),
 ('DK00000444', 137, 'TREN_GIA'),
 ('DK00000445', 137, 'TREN_GIA'),
 ('DK00000446', 137, 'TREN_GIA'),
 ('DK00000447', 137, 'TREN_GIA'),
 ('DK00000448', 138, 'TREN_GIA'),
 ('DK00000449', 138, 'TREN_GIA'),
 ('DK00000450', 138, 'TREN_GIA'),
 ('DK00000451', 138, 'TREN_GIA'),
 ('DK00000452', 138, 'TREN_GIA'),
 ('DK00000453', 138, 'TREN_GIA'),
 ('DK00000454', 138, 'TREN_GIA'),
 ('DK00000455', 138, 'TREN_GIA'),
 ('DK00000456', 138, 'TREN_GIA'),
 ('DK00000457', 139, 'TREN_GIA'),
 ('DK00000458', 139, 'TREN_GIA'),
 ('DK00000459', 139, 'TREN_GIA'),
 ('DK00000460', 139, 'TREN_GIA'),
 ('DK00000461', 139, 'TREN_GIA'),
 ('DK00000462', 139, 'TREN_GIA'),
 ('DK00000463', 139, 'TREN_GIA'),
 ('DK00000464', 140, 'TREN_GIA'),
 ('DK00000465', 140, 'TREN_GIA'),
 ('DK00000466', 140, 'TREN_GIA'),
 ('DK00000467', 140, 'TREN_GIA'),
 ('DK00000468', 140, 'TREN_GIA'),
 ('DK00000469', 140, 'TREN_GIA'),
 ('DK00000470', 140, 'DANG_MUON'),
 ('DK00000471', 140, 'TREN_GIA'),
 ('DK00000472', 140, 'TREN_GIA'),
 ('DK00000473', 140, 'TREN_GIA'),
 ('DK00000474', 140, 'DANG_MUON'),
 ('DK00000475', 141, 'TREN_GIA'),
 ('DK00000476', 141, 'TREN_GIA'),
 ('DK00000477', 141, 'TREN_GIA'),
 ('DK00000478', 141, 'TREN_GIA'),
 ('DK00000479', 141, 'TREN_GIA'),
 ('DK00000480', 141, 'TREN_GIA'),
 ('DK00000481', 141, 'TREN_GIA'),
 ('DK00000482', 141, 'TREN_GIA'),
 ('DK00000483', 142, 'TREN_GIA'),
 ('DK00000484', 142, 'TREN_GIA'),
 ('DK00000485', 142, 'DANG_MUON'),
 ('DK00000486', 142, 'TREN_GIA'),
 ('DK00000487', 142, 'TREN_GIA'),
 ('DK00000488', 142, 'TREN_GIA'),
 ('DK00000489', 142, 'TREN_GIA'),
 ('DK00000490', 142, 'TREN_GIA'),
 ('DK00000491', 142, 'TREN_GIA'),
 ('DK00000492', 142, 'TREN_GIA'),
 ('DK00000493', 142, 'TREN_GIA'),
 ('DK00000494', 143, 'TREN_GIA'),
 ('DK00000495', 143, 'TREN_GIA'),
 ('DK00000496', 143, 'TREN_GIA'),
 ('DK00000497', 143, 'TREN_GIA'),
 ('DK00000498', 143, 'TREN_GIA'),
 ('DK00000499', 143, 'TREN_GIA'),
 ('DK00000500', 143, 'TREN_GIA');
INSERT BanSach (MaDKCB, MaDauSach, TrangThai) VALUES
 ('DK00000501', 143, 'DANG_MUON'),
 ('DK00000502', 143, 'TREN_GIA'),
 ('DK00000503', 143, 'TREN_GIA'),
 ('DK00000504', 144, 'TREN_GIA'),
 ('DK00000505', 144, 'TREN_GIA'),
 ('DK00000506', 144, 'TREN_GIA'),
 ('DK00000507', 144, 'TREN_GIA'),
 ('DK00000508', 144, 'TREN_GIA'),
 ('DK00000509', 144, 'TREN_GIA'),
 ('DK00000510', 144, 'TREN_GIA'),
 ('DK00000511', 144, 'DANG_MUON'),
 ('DK00000512', 144, 'DANG_MUON'),
 ('DK00000513', 144, 'DANG_MUON'),
 ('DK00000514', 144, 'TREN_GIA'),
 ('DK00000515', 144, 'TREN_GIA'),
 ('DK00000516', 145, 'TREN_GIA'),
 ('DK00000517', 145, 'HONG'),
 ('DK00000518', 145, 'TREN_GIA'),
 ('DK00000519', 145, 'TREN_GIA'),
 ('DK00000520', 145, 'TREN_GIA'),
 ('DK00000521', 145, 'TREN_GIA'),
 ('DK00000522', 145, 'TREN_GIA'),
 ('DK00000523', 145, 'TREN_GIA'),
 ('DK00000524', 145, 'TREN_GIA'),
 ('DK00000525', 145, 'TREN_GIA'),
 ('DK00000526', 146, 'TREN_GIA'),
 ('DK00000527', 146, 'TREN_GIA'),
 ('DK00000528', 146, 'TREN_GIA'),
 ('DK00000529', 146, 'HONG'),
 ('DK00000530', 146, 'TREN_GIA'),
 ('DK00000531', 146, 'TREN_GIA'),
 ('DK00000532', 146, 'TREN_GIA'),
 ('DK00000533', 147, 'DANG_MUON'),
 ('DK00000534', 147, 'TREN_GIA'),
 ('DK00000535', 147, 'TREN_GIA'),
 ('DK00000536', 147, 'TREN_GIA'),
 ('DK00000537', 147, 'TREN_GIA'),
 ('DK00000538', 147, 'TREN_GIA'),
 ('DK00000539', 147, 'TREN_GIA'),
 ('DK00000540', 147, 'TREN_GIA'),
 ('DK00000541', 147, 'TREN_GIA'),
 ('DK00000542', 147, 'TREN_GIA'),
 ('DK00000543', 147, 'TREN_GIA'),
 ('DK00000544', 148, 'TREN_GIA'),
 ('DK00000545', 148, 'TREN_GIA'),
 ('DK00000546', 148, 'DANG_MUON'),
 ('DK00000547', 148, 'TREN_GIA'),
 ('DK00000548', 148, 'TREN_GIA'),
 ('DK00000549', 148, 'TREN_GIA'),
 ('DK00000550', 148, 'TREN_GIA'),
 ('DK00000551', 148, 'TREN_GIA'),
 ('DK00000552', 149, 'TREN_GIA'),
 ('DK00000553', 149, 'TREN_GIA'),
 ('DK00000554', 149, 'TREN_GIA'),
 ('DK00000555', 150, 'TREN_GIA'),
 ('DK00000556', 150, 'TREN_GIA'),
 ('DK00000557', 150, 'DANG_MUON'),
 ('DK00000558', 151, 'DANG_MUON'),
 ('DK00000559', 151, 'TREN_GIA'),
 ('DK00000560', 151, 'TREN_GIA'),
 ('DK00000561', 151, 'TREN_GIA'),
 ('DK00000562', 151, 'TREN_GIA'),
 ('DK00000563', 151, 'TREN_GIA'),
 ('DK00000564', 152, 'TREN_GIA'),
 ('DK00000565', 152, 'TREN_GIA'),
 ('DK00000566', 152, 'TREN_GIA'),
 ('DK00000567', 152, 'TREN_GIA'),
 ('DK00000568', 152, 'TREN_GIA'),
 ('DK00000569', 152, 'TREN_GIA'),
 ('DK00000570', 153, 'TREN_GIA'),
 ('DK00000571', 153, 'DANG_MUON'),
 ('DK00000572', 153, 'TREN_GIA'),
 ('DK00000573', 153, 'DANG_MUON'),
 ('DK00000574', 154, 'TREN_GIA'),
 ('DK00000575', 154, 'TREN_GIA'),
 ('DK00000576', 154, 'TREN_GIA'),
 ('DK00000577', 154, 'TREN_GIA'),
 ('DK00000578', 155, 'TREN_GIA'),
 ('DK00000579', 155, 'TREN_GIA'),
 ('DK00000580', 155, 'TREN_GIA'),
 ('DK00000581', 155, 'TREN_GIA'),
 ('DK00000582', 155, 'TREN_GIA'),
 ('DK00000583', 155, 'TREN_GIA'),
 ('DK00000584', 156, 'TREN_GIA'),
 ('DK00000585', 156, 'TREN_GIA'),
 ('DK00000586', 156, 'TREN_GIA'),
 ('DK00000587', 157, 'TREN_GIA'),
 ('DK00000588', 157, 'DANG_MUON'),
 ('DK00000589', 157, 'TREN_GIA'),
 ('DK00000590', 157, 'DANG_MUON'),
 ('DK00000591', 157, 'TREN_GIA'),
 ('DK00000592', 158, 'TREN_GIA'),
 ('DK00000593', 158, 'TREN_GIA'),
 ('DK00000594', 158, 'TREN_GIA'),
 ('DK00000595', 158, 'TREN_GIA'),
 ('DK00000596', 158, 'TREN_GIA'),
 ('DK00000597', 158, 'TREN_GIA'),
 ('DK00000598', 159, 'TREN_GIA'),
 ('DK00000599', 159, 'TREN_GIA'),
 ('DK00000600', 159, 'TREN_GIA'),
 ('DK00000601', 159, 'TREN_GIA'),
 ('DK00000602', 159, 'TREN_GIA'),
 ('DK00000603', 159, 'TREN_GIA'),
 ('DK00000604', 160, 'TREN_GIA'),
 ('DK00000605', 160, 'TREN_GIA'),
 ('DK00000606', 160, 'TREN_GIA'),
 ('DK00000607', 160, 'TREN_GIA'),
 ('DK00000608', 160, 'TREN_GIA'),
 ('DK00000609', 160, 'TREN_GIA'),
 ('DK00000610', 161, 'DANG_MUON'),
 ('DK00000611', 161, 'MAT'),
 ('DK00000612', 161, 'TREN_GIA'),
 ('DK00000613', 161, 'DANG_MUON'),
 ('DK00000614', 162, 'TREN_GIA'),
 ('DK00000615', 162, 'TREN_GIA'),
 ('DK00000616', 163, 'TREN_GIA'),
 ('DK00000617', 163, 'TREN_GIA'),
 ('DK00000618', 163, 'TREN_GIA'),
 ('DK00000619', 163, 'TREN_GIA'),
 ('DK00000620', 163, 'TREN_GIA'),
 ('DK00000621', 164, 'TREN_GIA'),
 ('DK00000622', 164, 'TREN_GIA'),
 ('DK00000623', 164, 'DANG_MUON'),
 ('DK00000624', 165, 'DANG_MUON'),
 ('DK00000625', 165, 'TREN_GIA'),
 ('DK00000626', 165, 'TREN_GIA'),
 ('DK00000627', 165, 'DANG_MUON'),
 ('DK00000628', 165, 'TREN_GIA'),
 ('DK00000629', 165, 'DANG_MUON'),
 ('DK00000630', 166, 'DANG_MUON'),
 ('DK00000631', 166, 'TREN_GIA'),
 ('DK00000632', 166, 'DANG_MUON'),
 ('DK00000633', 166, 'DANG_MUON'),
 ('DK00000634', 167, 'TREN_GIA'),
 ('DK00000635', 167, 'DANG_MUON'),
 ('DK00000636', 167, 'DANG_MUON'),
 ('DK00000637', 167, 'DANG_MUON'),
 ('DK00000638', 167, 'TREN_GIA'),
 ('DK00000639', 167, 'TREN_GIA'),
 ('DK00000640', 168, 'TREN_GIA'),
 ('DK00000641', 168, 'TREN_GIA'),
 ('DK00000642', 168, 'DANG_MUON'),
 ('DK00000643', 169, 'DANG_MUON'),
 ('DK00000644', 169, 'TREN_GIA'),
 ('DK00000645', 170, 'TREN_GIA'),
 ('DK00000646', 170, 'DANG_MUON'),
 ('DK00000647', 171, 'TREN_GIA'),
 ('DK00000648', 171, 'DANG_MUON'),
 ('DK00000649', 172, 'TREN_GIA'),
 ('DK00000650', 172, 'DANG_MUON'),
 ('DK00000651', 172, 'TREN_GIA'),
 ('DK00000652', 172, 'TREN_GIA'),
 ('DK00000653', 172, 'DANG_MUON'),
 ('DK00000654', 172, 'TREN_GIA'),
 ('DK00000655', 173, 'TREN_GIA'),
 ('DK00000656', 173, 'TREN_GIA'),
 ('DK00000657', 173, 'DANG_MUON'),
 ('DK00000658', 174, 'DANG_MUON'),
 ('DK00000659', 174, 'DANG_MUON'),
 ('DK00000660', 175, 'MAT'),
 ('DK00000661', 175, 'TREN_GIA'),
 ('DK00000662', 175, 'TREN_GIA'),
 ('DK00000663', 175, 'TREN_GIA'),
 ('DK00000664', 175, 'TREN_GIA'),
 ('DK00000665', 176, 'DANG_MUON'),
 ('DK00000666', 176, 'TREN_GIA'),
 ('DK00000667', 176, 'DANG_MUON'),
 ('DK00000668', 177, 'TREN_GIA'),
 ('DK00000669', 177, 'TREN_GIA'),
 ('DK00000670', 178, 'MAT'),
 ('DK00000671', 178, 'TREN_GIA'),
 ('DK00000672', 178, 'DANG_MUON'),
 ('DK00000673', 178, 'TREN_GIA'),
 ('DK00000674', 178, 'TREN_GIA'),
 ('DK00000675', 178, 'MAT'),
 ('DK00000676', 179, 'DANG_MUON'),
 ('DK00000677', 179, 'DANG_MUON'),
 ('DK00000678', 179, 'DANG_MUON'),
 ('DK00000679', 179, 'MAT'),
 ('DK00000680', 179, 'TREN_GIA'),
 ('DK00000681', 179, 'TREN_GIA'),
 ('DK00000682', 180, 'DANG_MUON'),
 ('DK00000683', 180, 'TREN_GIA'),
 ('DK00000684', 180, 'DANG_MUON'),
 ('DK00000685', 180, 'TREN_GIA'),
 ('DK00000686', 180, 'DANG_MUON'),
 ('DK00000687', 181, 'DANG_MUON'),
 ('DK00000688', 181, 'DANG_MUON'),
 ('DK00000689', 181, 'TREN_GIA'),
 ('DK00000690', 181, 'DANG_MUON'),
 ('DK00000691', 181, 'DANG_MUON'),
 ('DK00000692', 181, 'DANG_MUON'),
 ('DK00000693', 182, 'DANG_MUON'),
 ('DK00000694', 182, 'TREN_GIA'),
 ('DK00000695', 182, 'TREN_GIA'),
 ('DK00000696', 182, 'TREN_GIA'),
 ('DK00000697', 183, 'DANG_MUON'),
 ('DK00000698', 183, 'TREN_GIA'),
 ('DK00000699', 184, 'DANG_MUON'),
 ('DK00000700', 184, 'DANG_MUON');
INSERT BanSach (MaDKCB, MaDauSach, TrangThai) VALUES
 ('DK00000701', 184, 'DANG_MUON'),
 ('DK00000702', 184, 'TREN_GIA'),
 ('DK00000703', 185, 'DANG_MUON'),
 ('DK00000704', 185, 'TREN_GIA'),
 ('DK00000705', 185, 'DANG_MUON'),
 ('DK00000706', 185, 'DANG_MUON'),
 ('DK00000707', 186, 'TREN_GIA'),
 ('DK00000708', 186, 'TREN_GIA'),
 ('DK00000709', 186, 'TREN_GIA'),
 ('DK00000710', 187, 'TREN_GIA'),
 ('DK00000711', 187, 'TREN_GIA'),
 ('DK00000712', 187, 'DANG_MUON'),
 ('DK00000713', 188, 'TREN_GIA'),
 ('DK00000714', 188, 'TREN_GIA'),
 ('DK00000715', 188, 'TREN_GIA'),
 ('DK00000716', 189, 'MAT'),
 ('DK00000717', 189, 'TREN_GIA'),
 ('DK00000718', 190, 'TREN_GIA'),
 ('DK00000719', 190, 'TREN_GIA'),
 ('DK00000720', 190, 'DANG_MUON'),
 ('DK00000721', 190, 'DANG_MUON'),
 ('DK00000722', 191, 'DANG_MUON'),
 ('DK00000723', 191, 'TREN_GIA'),
 ('DK00000724', 191, 'DANG_MUON'),
 ('DK00000725', 192, 'TREN_GIA'),
 ('DK00000726', 192, 'TREN_GIA'),
 ('DK00000727', 192, 'TREN_GIA'),
 ('DK00000728', 193, 'TREN_GIA'),
 ('DK00000729', 193, 'DANG_MUON'),
 ('DK00000730', 193, 'TREN_GIA'),
 ('DK00000731', 193, 'TREN_GIA'),
 ('DK00000732', 193, 'DANG_MUON'),
 ('DK00000733', 193, 'TREN_GIA'),
 ('DK00000734', 194, 'DANG_MUON'),
 ('DK00000735', 194, 'DANG_MUON'),
 ('DK00000736', 194, 'TREN_GIA'),
 ('DK00000737', 195, 'DANG_MUON'),
 ('DK00000738', 195, 'DANG_MUON'),
 ('DK00000739', 195, 'TREN_GIA'),
 ('DK00000740', 195, 'DANG_MUON'),
 ('DK00000741', 195, 'TREN_GIA'),
 ('DK00000742', 195, 'TREN_GIA'),
 ('DK00000743', 196, 'DANG_MUON'),
 ('DK00000744', 196, 'TREN_GIA'),
 ('DK00000745', 196, 'TREN_GIA'),
 ('DK00000746', 196, 'TREN_GIA'),
 ('DK00000747', 197, 'DANG_MUON'),
 ('DK00000748', 197, 'DANG_MUON'),
 ('DK00000749', 198, 'TREN_GIA'),
 ('DK00000750', 198, 'DANG_MUON'),
 ('DK00000751', 198, 'MAT'),
 ('DK00000752', 198, 'DANG_MUON'),
 ('DK00000753', 198, 'TREN_GIA'),
 ('DK00000754', 198, 'TREN_GIA'),
 ('DK00000755', 199, 'TREN_GIA'),
 ('DK00000756', 199, 'TREN_GIA'),
 ('DK00000757', 199, 'DANG_MUON'),
 ('DK00000758', 199, 'DANG_MUON'),
 ('DK00000759', 200, 'TREN_GIA'),
 ('DK00000760', 200, 'TREN_GIA'),
 ('DK00000761', 200, 'DANG_MUON'),
 ('DK00000762', 201, 'DANG_MUON'),
 ('DK00000763', 201, 'DANG_MUON'),
 ('DK00000764', 201, 'TREN_GIA'),
 ('DK00000765', 201, 'DANG_MUON'),
 ('DK00000766', 201, 'TREN_GIA'),
 ('DK00000767', 201, 'TREN_GIA'),
 ('DK00000768', 202, 'TREN_GIA'),
 ('DK00000769', 202, 'DANG_MUON'),
 ('DK00000770', 202, 'TREN_GIA'),
 ('DK00000771', 202, 'TREN_GIA'),
 ('DK00000772', 203, 'TREN_GIA'),
 ('DK00000773', 203, 'TREN_GIA'),
 ('DK00000774', 203, 'TREN_GIA'),
 ('DK00000775', 203, 'DANG_MUON'),
 ('DK00000776', 204, 'TREN_GIA'),
 ('DK00000777', 204, 'MAT'),
 ('DK00000778', 204, 'TREN_GIA'),
 ('DK00000779', 204, 'TREN_GIA'),
 ('DK00000780', 204, 'TREN_GIA'),
 ('DK00000781', 205, 'DANG_MUON'),
 ('DK00000782', 205, 'DANG_MUON'),
 ('DK00000783', 205, 'TREN_GIA'),
 ('DK00000784', 205, 'DANG_MUON'),
 ('DK00000785', 205, 'DANG_MUON'),
 ('DK00000786', 205, 'DANG_MUON'),
 ('DK00000787', 206, 'TREN_GIA'),
 ('DK00000788', 207, 'DANG_MUON'),
 ('DK00000789', 207, 'TREN_GIA'),
 ('DK00000790', 208, 'TREN_GIA'),
 ('DK00000791', 208, 'TREN_GIA'),
 ('DK00000792', 209, 'TREN_GIA'),
 ('DK00000793', 209, 'TREN_GIA'),
 ('DK00000794', 210, 'DANG_MUON'),
 ('DK00000795', 210, 'TREN_GIA'),
 ('DK00000796', 211, 'DANG_MUON'),
 ('DK00000797', 212, 'TREN_GIA'),
 ('DK00000798', 212, 'DANG_MUON'),
 ('DK00000799', 213, 'TREN_GIA'),
 ('DK00000800', 213, 'TREN_GIA'),
 ('DK00000801', 214, 'TREN_GIA'),
 ('DK00000802', 215, 'TREN_GIA'),
 ('DK00000803', 216, 'DANG_MUON'),
 ('DK00000804', 217, 'MAT'),
 ('DK00000805', 217, 'TREN_GIA'),
 ('DK00000806', 218, 'DANG_MUON'),
 ('DK00000807', 219, 'DANG_MUON'),
 ('DK00000808', 219, 'DANG_MUON'),
 ('DK00000809', 220, 'DANG_MUON'),
 ('DK00000810', 221, 'TREN_GIA'),
 ('DK00000811', 222, 'TREN_GIA'),
 ('DK00000812', 223, 'TREN_GIA'),
 ('DK00000813', 223, 'MAT'),
 ('DK00000814', 224, 'TREN_GIA'),
 ('DK00000815', 224, 'DANG_MUON'),
 ('DK00000816', 225, 'DANG_MUON'),
 ('DK00000817', 226, 'TREN_GIA'),
 ('DK00000818', 227, 'TREN_GIA'),
 ('DK00000819', 228, 'TREN_GIA'),
 ('DK00000820', 229, 'DANG_MUON'),
 ('DK00000821', 230, 'DANG_MUON'),
 ('DK00000822', 231, 'DANG_MUON'),
 ('DK00000823', 232, 'DANG_MUON'),
 ('DK00000824', 233, 'TREN_GIA'),
 ('DK00000825', 234, 'TREN_GIA'),
 ('DK00000826', 235, 'DANG_MUON'),
 ('DK00000827', 236, 'DANG_MUON'),
 ('DK00000828', 237, 'TREN_GIA'),
 ('DK00000829', 238, 'TREN_GIA'),
 ('DK00000830', 239, 'TREN_GIA'),
 ('DK00000831', 240, 'DANG_MUON'),
 ('DK00000832', 241, 'TREN_GIA'),
 ('DK00000833', 241, 'TREN_GIA'),
 ('DK00000834', 241, 'TREN_GIA'),
 ('DK00000835', 242, 'TREN_GIA'),
 ('DK00000836', 242, 'MAT'),
 ('DK00000837', 242, 'TREN_GIA'),
 ('DK00000838', 243, 'TREN_GIA'),
 ('DK00000839', 243, 'TREN_GIA'),
 ('DK00000840', 244, 'TREN_GIA'),
 ('DK00000841', 244, 'MAT'),
 ('DK00000842', 245, 'TREN_GIA'),
 ('DK00000843', 245, 'TREN_GIA'),
 ('DK00000844', 245, 'DANG_MUON'),
 ('DK00000845', 246, 'DANG_MUON'),
 ('DK00000846', 246, 'TREN_GIA'),
 ('DK00000847', 247, 'DANG_MUON'),
 ('DK00000848', 247, 'TREN_GIA'),
 ('DK00000849', 248, 'DANG_MUON'),
 ('DK00000850', 248, 'TREN_GIA'),
 ('DK00000851', 248, 'DANG_MUON'),
 ('DK00000852', 248, 'TREN_GIA'),
 ('DK00000853', 249, 'TREN_GIA'),
 ('DK00000854', 249, 'TREN_GIA'),
 ('DK00000855', 249, 'TREN_GIA'),
 ('DK00000856', 249, 'TREN_GIA'),
 ('DK00000857', 250, 'DANG_MUON'),
 ('DK00000858', 250, 'TREN_GIA');

/* ---------- Bạn đọc: 95 (HV 70, CB 25) ---------- */
SET IDENTITY_INSERT BanDoc ON;
INSERT BanDoc (MaBanDoc, LoaiBanDoc, SoThe, HoTen, NgaySinh, CapBac, ChucVu, Lop, NgayCapThe, TrangThaiThe) VALUES
 (101, 'HV', 'HV2024101', N'Lê Thành Phúc', '2005-09-05', N'Binh nhất', N'Học viên', N'CNTT-K22A', '2024-09-02', 'HOAT_DONG'),
 (102, 'HV', 'HV2024102', N'Trịnh Đức Đạt', '2004-05-20', N'Hạ sĩ', N'Học viên', N'CHCNTT-K34', '2024-09-02', 'HOAT_DONG'),
 (103, 'HV', 'HV2024103', N'Trịnh Hải Thảo', '2005-09-17', N'Binh nhất', N'Học viên', N'ĐTVT-K22', '2024-09-11', 'HOAT_DONG'),
 (104, 'HV', 'HV2024104', N'Ngô Đức Đạt', '2005-08-25', N'Hạ sĩ', N'Học viên', N'ĐTVT-K21', '2024-09-13', 'HOAT_DONG'),
 (105, 'HV', 'HV2025105', N'Đặng Minh Quân', '2005-09-18', N'Hạ sĩ', N'Học viên', N'ĐTVT-K22', '2025-09-15', 'HOAT_DONG'),
 (106, 'HV', 'HV2025106', N'Trịnh Công Quân', '2006-04-26', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2025-09-14', 'HOAT_DONG'),
 (107, 'HV', 'HV2025107', N'Ngô Anh Tài', '2005-10-13', N'Binh nhất', N'Học viên', N'CNTT-K22A', '2025-09-08', 'HOAT_DONG'),
 (108, 'HV', 'HV2025108', N'Hoàng Công Nghĩa', '2005-02-11', N'Hạ sĩ', N'Học viên', N'ATTT-K22', '2025-09-05', 'HOAT_DONG'),
 (109, 'HV', 'HV2023109', N'Lương Mạnh Nghĩa', '2004-06-05', N'Học viên', N'Học viên', N'ĐTVT-K21', '2023-09-05', 'HOAT_DONG'),
 (110, 'HV', 'HV2025110', N'Phan Mạnh Toàn', '2005-01-18', N'Hạ sĩ', N'Học viên', N'CHCNTT-K34', '2025-09-07', 'HOAT_DONG'),
 (111, 'HV', 'HV2024111', N'Phạm Mạnh Thảo', '2003-11-27', N'Binh nhất', N'Học viên', N'ATTT-K21', '2024-09-06', 'HOAT_DONG'),
 (112, 'HV', 'HV2025112', N'Hồ Văn Toàn', '2004-03-01', N'Hạ sĩ', N'Học viên', N'CK-K21', '2025-09-12', 'HOAT_DONG'),
 (113, 'HV', 'HV2024113', N'Hoàng Thành Trung', '2004-08-11', N'Học viên', N'Học viên', N'CNTT-K21A', '2024-09-13', 'HOAT_DONG'),
 (114, 'HV', 'HV2023114', N'Phạm Mạnh Nghĩa', '2003-01-25', N'Binh nhất', N'Học viên', N'ATTT-K22', '2023-09-09', 'KHOA'),
 (115, 'HV', 'HV2024115', N'Ngô Đức Khánh', '2003-01-04', N'Binh nhất', N'Học viên', N'ĐTVT-K22', '2024-09-04', 'HOAT_DONG'),
 (116, 'HV', 'HV2024116', N'Võ Tiến Hùng', '2003-05-03', N'Trung sĩ', N'Học viên', N'CHĐT-K34', '2024-09-09', 'HOAT_DONG'),
 (117, 'HV', 'HV2025117', N'Lương Minh Hà', '2006-05-14', N'Học viên', N'Học viên', N'CNTT-K22A', '2025-09-09', 'HOAT_DONG'),
 (118, 'HV', 'HV2025118', N'Đinh Quang Linh', '2004-11-11', N'Hạ sĩ', N'Học viên', N'ĐTVT-K22', '2025-09-06', 'HOAT_DONG'),
 (119, 'HV', 'HV2025119', N'Trịnh Hữu Thảo', '2005-05-02', N'Trung sĩ', N'Học viên', N'CNTT-K22A', '2025-09-01', 'HOAT_DONG'),
 (120, 'HV', 'HV2024120', N'Ngô Hữu Vinh', '2005-06-09', N'Trung sĩ', N'Học viên', N'ĐTVT-K21', '2024-09-04', 'HOAT_DONG'),
 (121, 'HV', 'HV2025121', N'Trần Trung Trung', '2006-12-24', N'Hạ sĩ', N'Học viên', N'ATTT-K22', '2025-09-10', 'HOAT_DONG'),
 (122, 'HV', 'HV2023122', N'Đinh Xuân Quân', '2003-06-22', N'Hạ sĩ', N'Học viên', N'ĐTVT-K22', '2023-09-03', 'HOAT_DONG'),
 (123, 'HV', 'HV2023123', N'Lương Trung Huy', '2003-09-17', N'Trung sĩ', N'Học viên', N'CHCNTT-K34', '2023-09-02', 'HOAT_DONG'),
 (124, 'HV', 'HV2025124', N'Võ Văn Vinh', '2006-04-14', N'Binh nhất', N'Học viên', N'CK-K21', '2025-09-04', 'HOAT_DONG'),
 (125, 'HV', 'HV2024125', N'Trịnh Minh Quân', '2004-11-13', N'Binh nhất', N'Học viên', N'CNTT-K22A', '2024-09-10', 'HOAT_DONG'),
 (126, 'HV', 'HV2025126', N'Hoàng Thị Hoàng', '2006-11-19', N'Học viên', N'Học viên', N'CHCNTT-K34', '2025-09-14', 'HOAT_DONG'),
 (127, 'HV', 'HV2023127', N'Bùi Anh Phúc', '2004-03-09', N'Hạ sĩ', N'Học viên', N'CNTT-K22A', '2023-09-08', 'HOAT_DONG'),
 (128, 'HV', 'HV2023128', N'Vũ Thị Dũng', '2004-11-05', N'Trung sĩ', N'Học viên', N'CHCNTT-K34', '2023-09-10', 'HOAT_DONG'),
 (129, 'HV', 'HV2024129', N'Lương Văn Phúc', '2005-09-12', N'Học viên', N'Học viên', N'ATTT-K22', '2024-09-11', 'HOAT_DONG'),
 (130, 'HV', 'HV2025130', N'Lý Minh Quân', '2006-12-17', N'Học viên', N'Học viên', N'ATTT-K22', '2025-09-01', 'HOAT_DONG'),
 (131, 'HV', 'HV2023131', N'Phạm Thành Nam', '2003-01-06', N'Binh nhất', N'Học viên', N'CNTT-K21B', '2023-09-07', 'HOAT_DONG'),
 (132, 'HV', 'HV2025132', N'Lý Quang Hùng', '2006-04-22', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2025-09-06', 'HOAT_DONG'),
 (133, 'HV', 'HV2023133', N'Lương Trung Tuấn', '2002-07-15', N'Hạ sĩ', N'Học viên', N'CHĐT-K34', '2023-09-04', 'HOAT_DONG'),
 (134, 'HV', 'HV2024134', N'Phan Hải Linh', '2005-04-24', N'Binh nhất', N'Học viên', N'CNTT-K21B', '2024-09-13', 'HOAT_DONG'),
 (135, 'HV', 'HV2023135', N'Ngô Thị Hùng', '2004-03-07', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2023-09-15', 'HOAT_DONG'),
 (136, 'HV', 'HV2024136', N'Nguyễn Xuân Hoàng', '2003-11-26', N'Hạ sĩ', N'Học viên', N'ĐTVT-K21', '2024-09-12', 'HOAT_DONG'),
 (137, 'HV', 'HV2024137', N'Dương Văn Linh', '2003-08-09', N'Hạ sĩ', N'Học viên', N'ATTT-K22', '2024-09-03', 'HOAT_DONG'),
 (138, 'HV', 'HV2023138', N'Hoàng Xuân Lâm', '2003-08-13', N'Học viên', N'Học viên', N'CHĐT-K34', '2023-09-11', 'HOAT_DONG'),
 (139, 'HV', 'HV2025139', N'Hồ Anh Nam', '2004-02-15', N'Trung sĩ', N'Học viên', N'ĐTVT-K22', '2025-09-09', 'HOAT_DONG'),
 (140, 'HV', 'HV2025140', N'Đinh Đức Nghĩa', '2005-01-03', N'Học viên', N'Học viên', N'CNTT-K21B', '2025-09-09', 'HOAT_DONG'),
 (141, 'HV', 'HV2024141', N'Phạm Công Vinh', '2003-08-18', N'Học viên', N'Học viên', N'CNTT-K22A', '2024-09-15', 'HOAT_DONG'),
 (142, 'HV', 'HV2024142', N'Hoàng Văn Hà', '2004-02-06', N'Hạ sĩ', N'Học viên', N'CNTT-K21A', '2024-09-01', 'HOAT_DONG'),
 (143, 'HV', 'HV2025143', N'Lê Anh Hải', '2004-06-23', N'Binh nhất', N'Học viên', N'ĐTVT-K21', '2025-09-08', 'HOAT_DONG'),
 (144, 'HV', 'HV2023144', N'Hồ Thị Vinh', '2002-04-13', N'Binh nhất', N'Học viên', N'CK-K21', '2023-09-14', 'HOAT_DONG'),
 (145, 'HV', 'HV2024145', N'Lý Văn Thảo', '2005-10-06', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2024-09-13', 'HOAT_DONG'),
 (146, 'HV', 'HV2023146', N'Trịnh Tiến Thành', '2003-09-01', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2023-09-07', 'HOAT_DONG'),
 (147, 'HV', 'HV2025147', N'Trần Xuân Vinh', '2006-05-08', N'Hạ sĩ', N'Học viên', N'ĐTVT-K21', '2025-09-13', 'KHOA'),
 (148, 'HV', 'HV2024148', N'Nguyễn Thành Hùng', '2003-02-19', N'Hạ sĩ', N'Học viên', N'CNTT-K22B', '2024-09-10', 'HOAT_DONG'),
 (149, 'HV', 'HV2023149', N'Lương Minh Vinh', '2003-02-26', N'Học viên', N'Học viên', N'ATTT-K21', '2023-09-07', 'HOAT_DONG'),
 (150, 'HV', 'HV2023150', N'Đặng Quang Dũng', '2003-03-17', N'Hạ sĩ', N'Học viên', N'ĐTVT-K22', '2023-09-02', 'HOAT_DONG'),
 (151, 'HV', 'HV2024151', N'Vũ Hải Cường', '2005-12-27', N'Học viên', N'Học viên', N'ATTT-K22', '2024-09-09', 'HOAT_DONG'),
 (152, 'HV', 'HV2025152', N'Trần Thành Vinh', '2004-11-02', N'Binh nhất', N'Học viên', N'CHCNTT-K34', '2025-09-11', 'HOAT_DONG'),
 (153, 'HV', 'HV2024153', N'Trần Hữu Giang', '2005-11-03', N'Hạ sĩ', N'Học viên', N'CNTT-K22B', '2024-09-01', 'HOAT_DONG'),
 (154, 'HV', 'HV2024154', N'Trần Ngọc Nam', '2005-12-24', N'Binh nhất', N'Học viên', N'CK-K21', '2024-09-11', 'HOAT_DONG'),
 (155, 'HV', 'HV2025155', N'Lương Quang Thảo', '2006-09-12', N'Binh nhất', N'Học viên', N'CK-K21', '2025-09-07', 'HOAT_DONG'),
 (156, 'HV', 'HV2024156', N'Lê Quang Cường', '2005-07-13', N'Học viên', N'Học viên', N'ATTT-K22', '2024-09-11', 'HOAT_DONG'),
 (157, 'HV', 'HV2025157', N'Vũ Minh Minh', '2006-09-07', N'Hạ sĩ', N'Học viên', N'ATTT-K21', '2025-09-05', 'HOAT_DONG'),
 (158, 'HV', 'HV2025158', N'Vũ Ngọc Giang', '2006-06-03', N'Binh nhất', N'Học viên', N'CK-K22', '2025-09-14', 'HOAT_DONG'),
 (159, 'HV', 'HV2025159', N'Đặng Trung Linh', '2004-03-22', N'Hạ sĩ', N'Học viên', N'CNTT-K22A', '2025-09-08', 'KHOA'),
 (160, 'HV', 'HV2025160', N'Phạm Minh An', '2005-02-23', N'Trung sĩ', N'Học viên', N'CHCNTT-K34', '2025-09-07', 'HOAT_DONG'),
 (161, 'HV', 'HV2025161', N'Hồ Xuân Tài', '2006-12-22', N'Học viên', N'Học viên', N'CHCNTT-K34', '2025-09-05', 'HOAT_DONG'),
 (162, 'HV', 'HV2023162', N'Phạm Công Minh', '2003-10-22', N'Binh nhất', N'Học viên', N'ĐTVT-K21', '2023-09-12', 'HOAT_DONG'),
 (163, 'HV', 'HV2025163', N'Nguyễn Văn Sơn', '2004-03-23', N'Trung sĩ', N'Học viên', N'CK-K22', '2025-09-02', 'HOAT_DONG'),
 (164, 'HV', 'HV2023164', N'Trịnh Anh Hùng', '2002-09-22', N'Trung sĩ', N'Học viên', N'CNTT-K21B', '2023-09-02', 'HOAT_DONG'),
 (165, 'HV', 'HV2023165', N'Nguyễn Tiến Phúc', '2004-07-09', N'Học viên', N'Học viên', N'ATTT-K22', '2023-09-10', 'HOAT_DONG'),
 (166, 'HV', 'HV2024166', N'Hoàng Công An', '2004-10-04', N'Học viên', N'Học viên', N'CNTT-K22B', '2024-09-14', 'HOAT_DONG'),
 (167, 'HV', 'HV2024167', N'Phan Anh Đạt', '2004-05-15', N'Trung sĩ', N'Học viên', N'CHĐT-K34', '2024-09-14', 'HOAT_DONG'),
 (168, 'HV', 'HV2024168', N'Bùi Ngọc Trung', '2004-05-28', N'Hạ sĩ', N'Học viên', N'CNTT-K22A', '2024-09-02', 'HOAT_DONG'),
 (169, 'HV', 'HV2025169', N'Lương Văn Long', '2006-12-10', N'Trung sĩ', N'Học viên', N'CNTT-K22B', '2025-09-14', 'HOAT_DONG'),
 (170, 'HV', 'HV2025170', N'Hồ Minh Hà', '2006-07-05', N'Hạ sĩ', N'Học viên', N'CHCNTT-K34', '2025-09-09', 'KHOA'),
 (171, 'CB', 'CB0101', N'Võ Tiến Phúc', '1984-09-18', N'Thượng tá', N'Phó chủ nhiệm khoa', NULL, '2020-06-28', 'HOAT_DONG'),
 (172, 'CB', 'CB0102', N'Đặng Minh Phúc', '1986-01-24', N'Đại úy', N'Trợ lý', NULL, '2019-07-22', 'HOAT_DONG'),
 (173, 'CB', 'CB0103', N'Hoàng Ngọc Thành', '1990-11-16', N'Thiếu úy', N'Chủ nhiệm bộ môn', NULL, '2020-12-02', 'HOAT_DONG'),
 (174, 'CB', 'CB0104', N'Đinh Thành Phúc', '1997-07-08', N'Thiếu tá', N'Kỹ thuật viên', NULL, '2023-10-17', 'HOAT_DONG'),
 (175, 'CB', 'CB0105', N'Ngô Anh Thành', '1983-09-08', N'Thiếu úy', N'Nghiên cứu viên', NULL, '2022-07-13', 'HOAT_DONG'),
 (176, 'CB', 'CB0106', N'Ngô Trung Minh', '1991-09-19', N'Thượng tá', N'Trợ lý', NULL, '2024-12-28', 'HOAT_DONG'),
 (177, 'CB', 'CB0107', N'Phạm Quang Long', '1972-03-16', N'Thượng tá', N'Nghiên cứu viên', NULL, '2024-03-14', 'HOAT_DONG'),
 (178, 'CB', 'CB0108', N'Võ Thành Bình', '1988-09-03', N'Trung úy', N'Giảng viên', NULL, '2019-07-04', 'HOAT_DONG'),
 (179, 'CB', 'CB0109', N'Ngô Mạnh Hà', '1986-07-08', N'Trung tá', N'Trợ lý', NULL, '2018-02-03', 'HOAT_DONG'),
 (180, 'CB', 'CB0110', N'Hồ Mạnh Hoàng', '1996-08-21', N'Thượng tá', N'Giảng viên', NULL, '2023-02-27', 'HOAT_DONG'),
 (181, 'CB', 'CB0111', N'Võ Trung Thảo', '1998-06-20', N'Thượng úy', N'Giảng viên', NULL, '2018-06-08', 'HOAT_DONG'),
 (182, 'CB', 'CB0112', N'Phan Ngọc Hà', '1976-09-26', N'Thượng tá', N'Kỹ thuật viên', NULL, '2019-02-01', 'HOAT_DONG'),
 (183, 'CB', 'CB0113', N'Phan Công Đạt', '1993-08-16', N'Thiếu úy', N'Nghiên cứu viên', NULL, '2021-06-24', 'HOAT_DONG'),
 (184, 'CB', 'CB0114', N'Trần Công Huy', '1975-07-21', N'Trung úy', N'Trợ lý', NULL, '2023-09-17', 'HOAT_DONG'),
 (185, 'CB', 'CB0115', N'Lý Đức Tài', '1979-03-01', N'Thượng úy', N'Chủ nhiệm bộ môn', NULL, '2022-05-09', 'HOAT_DONG'),
 (186, 'CB', 'CB0116', N'Lý Anh Hà', '1996-12-08', N'Trung tá', N'Kỹ thuật viên', NULL, '2018-07-21', 'HOAT_DONG'),
 (187, 'CB', 'CB0117', N'Bùi Thành Tuấn', '1974-10-28', N'Thiếu tá', N'Giảng viên chính', NULL, '2023-10-17', 'HOAT_DONG'),
 (188, 'CB', 'CB0118', N'Đinh Công Nam', '1977-01-18', N'Thiếu tá', N'Chủ nhiệm bộ môn', NULL, '2021-05-14', 'HOAT_DONG'),
 (189, 'CB', 'CB0119', N'Bùi Quang Việt', '1995-03-12', N'Thiếu tá', N'Trợ lý', NULL, '2020-02-28', 'HOAT_DONG'),
 (190, 'CB', 'CB0120', N'Đặng Văn Khánh', '1991-10-20', N'Trung tá', N'Phó chủ nhiệm khoa', NULL, '2020-12-21', 'HOAT_DONG'),
 (191, 'CB', 'CB0121', N'Hồ Công Tuấn', '1975-10-15', N'Thượng tá', N'Phó chủ nhiệm khoa', NULL, '2018-06-28', 'HOAT_DONG'),
 (192, 'CB', 'CB0122', N'Lý Anh Việt', '1998-10-11', N'Thượng tá', N'Trợ lý', NULL, '2018-06-13', 'HOAT_DONG'),
 (193, 'CB', 'CB0123', N'Ngô Anh Nam', '1995-08-01', N'Trung tá', N'Nghiên cứu viên', NULL, '2021-01-20', 'HOAT_DONG'),
 (194, 'CB', 'CB0124', N'Đỗ Xuân Dũng', '1972-02-25', N'Trung tá', N'Nghiên cứu viên', NULL, '2020-07-10', 'HOAT_DONG'),
 (195, 'CB', 'CB0125', N'Bùi Văn Long', '1994-04-02', N'Trung úy', N'Giảng viên chính', NULL, '2019-01-23', 'HOAT_DONG');
SET IDENTITY_INSERT BanDoc OFF;

/* ---------- Phiếu mượn: 276 ---------- */
SET IDENTITY_INSERT PhieuMuon ON;
INSERT PhieuMuon (MaPhieuMuon, MaBanDoc, NgayMuon, MaNVLap, VuotHanMuc, MaNVXacNhanVuot) VALUES
 (1001, 101, DATEADD(DAY, -373, @Hom), 2, 0, NULL),
 (1002, 101, DATEADD(DAY, -258, @Hom), 2, 0, NULL),
 (1003, 102, DATEADD(DAY, -301, @Hom), 3, 0, NULL),
 (1004, 102, DATEADD(DAY, -364, @Hom), 2, 0, NULL),
 (1005, 102, DATEADD(DAY, -217, @Hom), 2, 0, NULL),
 (1006, 103, DATEADD(DAY, -109, @Hom), 3, 0, NULL),
 (1007, 104, DATEADD(DAY, -403, @Hom), 3, 0, NULL),
 (1008, 104, DATEADD(DAY, -175, @Hom), 2, 0, NULL),
 (1009, 105, DATEADD(DAY, -96, @Hom), 2, 0, NULL),
 (1010, 105, DATEADD(DAY, -170, @Hom), 3, 0, NULL),
 (1011, 106, DATEADD(DAY, -81, @Hom), 3, 0, NULL),
 (1012, 106, DATEADD(DAY, -65, @Hom), 3, 0, NULL),
 (1013, 107, DATEADD(DAY, -151, @Hom), 2, 0, NULL),
 (1014, 107, DATEADD(DAY, -98, @Hom), 2, 0, NULL),
 (1015, 107, DATEADD(DAY, -407, @Hom), 3, 0, NULL),
 (1016, 108, DATEADD(DAY, -256, @Hom), 2, 0, NULL),
 (1017, 108, DATEADD(DAY, -385, @Hom), 2, 0, NULL),
 (1018, 109, DATEADD(DAY, -408, @Hom), 2, 0, NULL),
 (1019, 109, DATEADD(DAY, -390, @Hom), 3, 0, NULL),
 (1020, 109, DATEADD(DAY, -104, @Hom), 3, 0, NULL),
 (1021, 110, DATEADD(DAY, -108, @Hom), 2, 0, NULL),
 (1022, 111, DATEADD(DAY, -180, @Hom), 3, 0, NULL),
 (1023, 112, DATEADD(DAY, -398, @Hom), 3, 0, NULL),
 (1024, 113, DATEADD(DAY, -390, @Hom), 3, 0, NULL),
 (1025, 115, DATEADD(DAY, -284, @Hom), 3, 0, NULL),
 (1026, 115, DATEADD(DAY, -286, @Hom), 2, 0, NULL),
 (1027, 115, DATEADD(DAY, -323, @Hom), 2, 0, NULL),
 (1028, 116, DATEADD(DAY, -82, @Hom), 2, 0, NULL),
 (1029, 116, DATEADD(DAY, -290, @Hom), 3, 0, NULL),
 (1030, 117, DATEADD(DAY, -133, @Hom), 2, 0, NULL),
 (1031, 117, DATEADD(DAY, -354, @Hom), 3, 0, NULL),
 (1032, 118, DATEADD(DAY, -197, @Hom), 3, 0, NULL),
 (1033, 118, DATEADD(DAY, -383, @Hom), 2, 0, NULL),
 (1034, 119, DATEADD(DAY, -416, @Hom), 3, 0, NULL),
 (1035, 119, DATEADD(DAY, -308, @Hom), 3, 0, NULL),
 (1036, 120, DATEADD(DAY, -228, @Hom), 2, 0, NULL),
 (1037, 121, DATEADD(DAY, -199, @Hom), 2, 0, NULL),
 (1038, 121, DATEADD(DAY, -111, @Hom), 2, 0, NULL),
 (1039, 122, DATEADD(DAY, -378, @Hom), 2, 0, NULL),
 (1040, 122, DATEADD(DAY, -137, @Hom), 3, 0, NULL),
 (1041, 122, DATEADD(DAY, -330, @Hom), 3, 0, NULL),
 (1042, 123, DATEADD(DAY, -376, @Hom), 2, 0, NULL),
 (1043, 123, DATEADD(DAY, -238, @Hom), 2, 0, NULL),
 (1044, 123, DATEADD(DAY, -275, @Hom), 2, 0, NULL),
 (1045, 124, DATEADD(DAY, -357, @Hom), 3, 0, NULL),
 (1046, 124, DATEADD(DAY, -386, @Hom), 2, 0, NULL),
 (1047, 124, DATEADD(DAY, -229, @Hom), 3, 0, NULL),
 (1048, 125, DATEADD(DAY, -205, @Hom), 3, 0, NULL),
 (1049, 125, DATEADD(DAY, -292, @Hom), 2, 0, NULL),
 (1050, 126, DATEADD(DAY, -414, @Hom), 2, 0, NULL),
 (1051, 126, DATEADD(DAY, -300, @Hom), 3, 0, NULL),
 (1052, 127, DATEADD(DAY, -331, @Hom), 3, 0, NULL),
 (1053, 127, DATEADD(DAY, -200, @Hom), 2, 0, NULL),
 (1054, 127, DATEADD(DAY, -389, @Hom), 3, 0, NULL),
 (1055, 128, DATEADD(DAY, -196, @Hom), 3, 0, NULL),
 (1056, 129, DATEADD(DAY, -205, @Hom), 2, 0, NULL),
 (1057, 130, DATEADD(DAY, -135, @Hom), 3, 0, NULL),
 (1058, 131, DATEADD(DAY, -169, @Hom), 2, 0, NULL),
 (1059, 132, DATEADD(DAY, -261, @Hom), 2, 0, NULL),
 (1060, 133, DATEADD(DAY, -263, @Hom), 2, 0, NULL),
 (1061, 134, DATEADD(DAY, -272, @Hom), 2, 0, NULL),
 (1062, 134, DATEADD(DAY, -373, @Hom), 2, 0, NULL),
 (1063, 134, DATEADD(DAY, -170, @Hom), 3, 0, NULL),
 (1064, 135, DATEADD(DAY, -274, @Hom), 3, 0, NULL),
 (1065, 136, DATEADD(DAY, -230, @Hom), 2, 0, NULL),
 (1066, 136, DATEADD(DAY, -370, @Hom), 2, 0, NULL),
 (1067, 137, DATEADD(DAY, -410, @Hom), 3, 0, NULL),
 (1068, 137, DATEADD(DAY, -395, @Hom), 2, 0, NULL),
 (1069, 138, DATEADD(DAY, -296, @Hom), 2, 0, NULL),
 (1070, 139, DATEADD(DAY, -210, @Hom), 3, 0, NULL),
 (1071, 139, DATEADD(DAY, -255, @Hom), 3, 0, NULL),
 (1072, 139, DATEADD(DAY, -103, @Hom), 3, 0, NULL),
 (1073, 140, DATEADD(DAY, -365, @Hom), 2, 0, NULL),
 (1074, 140, DATEADD(DAY, -208, @Hom), 2, 0, NULL),
 (1075, 140, DATEADD(DAY, -333, @Hom), 2, 0, NULL),
 (1076, 141, DATEADD(DAY, -264, @Hom), 3, 0, NULL),
 (1077, 142, DATEADD(DAY, -108, @Hom), 3, 0, NULL),
 (1078, 142, DATEADD(DAY, -238, @Hom), 3, 0, NULL),
 (1079, 143, DATEADD(DAY, -164, @Hom), 2, 0, NULL),
 (1080, 143, DATEADD(DAY, -201, @Hom), 3, 0, NULL),
 (1081, 143, DATEADD(DAY, -383, @Hom), 2, 0, NULL),
 (1082, 145, DATEADD(DAY, -196, @Hom), 3, 0, NULL),
 (1083, 146, DATEADD(DAY, -198, @Hom), 2, 0, NULL),
 (1084, 146, DATEADD(DAY, -242, @Hom), 3, 0, NULL),
 (1085, 148, DATEADD(DAY, -419, @Hom), 3, 0, NULL),
 (1086, 148, DATEADD(DAY, -149, @Hom), 2, 0, NULL),
 (1087, 149, DATEADD(DAY, -234, @Hom), 3, 0, NULL),
 (1088, 149, DATEADD(DAY, -391, @Hom), 2, 0, NULL),
 (1089, 150, DATEADD(DAY, -332, @Hom), 3, 0, NULL),
 (1090, 151, DATEADD(DAY, -192, @Hom), 2, 0, NULL),
 (1091, 151, DATEADD(DAY, -61, @Hom), 3, 0, NULL),
 (1092, 151, DATEADD(DAY, -76, @Hom), 2, 0, NULL),
 (1093, 152, DATEADD(DAY, -322, @Hom), 2, 0, NULL),
 (1094, 152, DATEADD(DAY, -85, @Hom), 3, 0, NULL),
 (1095, 152, DATEADD(DAY, -199, @Hom), 3, 0, NULL),
 (1096, 154, DATEADD(DAY, -221, @Hom), 3, 0, NULL),
 (1097, 154, DATEADD(DAY, -399, @Hom), 2, 0, NULL),
 (1098, 155, DATEADD(DAY, -355, @Hom), 3, 0, NULL),
 (1099, 155, DATEADD(DAY, -221, @Hom), 3, 0, NULL),
 (1100, 156, DATEADD(DAY, -411, @Hom), 2, 0, NULL),
 (1101, 157, DATEADD(DAY, -197, @Hom), 3, 0, NULL),
 (1102, 157, DATEADD(DAY, -273, @Hom), 3, 0, NULL),
 (1103, 157, DATEADD(DAY, -334, @Hom), 2, 0, NULL),
 (1104, 158, DATEADD(DAY, -244, @Hom), 3, 0, NULL),
 (1105, 160, DATEADD(DAY, -371, @Hom), 3, 0, NULL),
 (1106, 160, DATEADD(DAY, -241, @Hom), 3, 0, NULL),
 (1107, 160, DATEADD(DAY, -420, @Hom), 2, 0, NULL),
 (1108, 161, DATEADD(DAY, -337, @Hom), 3, 0, NULL),
 (1109, 161, DATEADD(DAY, -110, @Hom), 2, 0, NULL),
 (1110, 161, DATEADD(DAY, -163, @Hom), 2, 0, NULL),
 (1111, 162, DATEADD(DAY, -367, @Hom), 3, 0, NULL),
 (1112, 162, DATEADD(DAY, -290, @Hom), 3, 0, NULL),
 (1113, 163, DATEADD(DAY, -196, @Hom), 2, 0, NULL),
 (1114, 164, DATEADD(DAY, -367, @Hom), 3, 0, NULL),
 (1115, 164, DATEADD(DAY, -399, @Hom), 2, 0, NULL),
 (1116, 165, DATEADD(DAY, -384, @Hom), 3, 0, NULL),
 (1117, 166, DATEADD(DAY, -387, @Hom), 2, 0, NULL),
 (1118, 167, DATEADD(DAY, -419, @Hom), 3, 0, NULL),
 (1119, 167, DATEADD(DAY, -392, @Hom), 3, 0, NULL),
 (1120, 168, DATEADD(DAY, -367, @Hom), 3, 0, NULL),
 (1121, 168, DATEADD(DAY, -368, @Hom), 3, 0, NULL),
 (1122, 168, DATEADD(DAY, -259, @Hom), 3, 0, NULL),
 (1123, 169, DATEADD(DAY, -387, @Hom), 3, 0, NULL),
 (1124, 169, DATEADD(DAY, -305, @Hom), 3, 0, NULL),
 (1125, 169, DATEADD(DAY, -387, @Hom), 2, 0, NULL),
 (1126, 171, DATEADD(DAY, -133, @Hom), 3, 0, NULL),
 (1127, 172, DATEADD(DAY, -295, @Hom), 2, 0, NULL),
 (1128, 172, DATEADD(DAY, -242, @Hom), 2, 0, NULL),
 (1129, 172, DATEADD(DAY, -250, @Hom), 3, 0, NULL),
 (1130, 173, DATEADD(DAY, -290, @Hom), 2, 0, NULL),
 (1131, 174, DATEADD(DAY, -107, @Hom), 2, 0, NULL),
 (1132, 175, DATEADD(DAY, -368, @Hom), 2, 0, NULL),
 (1133, 175, DATEADD(DAY, -130, @Hom), 2, 0, NULL),
 (1134, 176, DATEADD(DAY, -376, @Hom), 2, 0, NULL),
 (1135, 177, DATEADD(DAY, -88, @Hom), 2, 0, NULL),
 (1136, 177, DATEADD(DAY, -315, @Hom), 3, 0, NULL),
 (1137, 178, DATEADD(DAY, -183, @Hom), 3, 0, NULL),
 (1138, 178, DATEADD(DAY, -285, @Hom), 3, 0, NULL),
 (1139, 179, DATEADD(DAY, -183, @Hom), 2, 0, NULL),
 (1140, 180, DATEADD(DAY, -282, @Hom), 3, 0, NULL),
 (1141, 181, DATEADD(DAY, -152, @Hom), 3, 0, NULL),
 (1142, 181, DATEADD(DAY, -404, @Hom), 3, 0, NULL),
 (1143, 181, DATEADD(DAY, -413, @Hom), 2, 0, NULL),
 (1144, 182, DATEADD(DAY, -184, @Hom), 2, 0, NULL),
 (1145, 182, DATEADD(DAY, -293, @Hom), 3, 0, NULL),
 (1146, 183, DATEADD(DAY, -270, @Hom), 3, 0, NULL),
 (1147, 183, DATEADD(DAY, -203, @Hom), 3, 0, NULL),
 (1148, 184, DATEADD(DAY, -177, @Hom), 3, 0, NULL),
 (1149, 184, DATEADD(DAY, -369, @Hom), 3, 0, NULL),
 (1150, 184, DATEADD(DAY, -406, @Hom), 3, 0, NULL),
 (1151, 185, DATEADD(DAY, -205, @Hom), 3, 0, NULL),
 (1152, 185, DATEADD(DAY, -99, @Hom), 3, 0, NULL),
 (1153, 186, DATEADD(DAY, -409, @Hom), 3, 0, NULL),
 (1154, 186, DATEADD(DAY, -288, @Hom), 3, 0, NULL),
 (1155, 186, DATEADD(DAY, -365, @Hom), 3, 0, NULL),
 (1156, 187, DATEADD(DAY, -190, @Hom), 2, 0, NULL),
 (1157, 188, DATEADD(DAY, -194, @Hom), 3, 0, NULL),
 (1158, 188, DATEADD(DAY, -283, @Hom), 2, 0, NULL),
 (1159, 189, DATEADD(DAY, -340, @Hom), 2, 0, NULL),
 (1160, 189, DATEADD(DAY, -388, @Hom), 2, 0, NULL),
 (1161, 190, DATEADD(DAY, -192, @Hom), 2, 0, NULL),
 (1162, 190, DATEADD(DAY, -299, @Hom), 3, 0, NULL),
 (1163, 191, DATEADD(DAY, -305, @Hom), 2, 0, NULL),
 (1164, 192, DATEADD(DAY, -72, @Hom), 2, 0, NULL),
 (1165, 193, DATEADD(DAY, -218, @Hom), 2, 0, NULL),
 (1166, 194, DATEADD(DAY, -244, @Hom), 3, 0, NULL),
 (1167, 195, DATEADD(DAY, -371, @Hom), 3, 0, NULL),
 (1168, 195, DATEADD(DAY, -328, @Hom), 2, 0, NULL),
 (1169, 106, DATEADD(DAY, -215, @Hom), 3, 0, NULL),
 (1170, 119, DATEADD(DAY, -202, @Hom), 3, 0, NULL),
 (1171, 153, DATEADD(DAY, -210, @Hom), 3, 0, NULL),
 (1172, 124, DATEADD(DAY, -225, @Hom), 3, 0, NULL),
 (1173, 146, DATEADD(DAY, -210, @Hom), 2, 0, NULL),
 (1174, 156, DATEADD(DAY, -247, @Hom), 2, 0, NULL),
 (1175, 179, DATEADD(DAY, -207, @Hom), 3, 0, NULL),
 (1176, 192, DATEADD(DAY, -205, @Hom), 2, 0, NULL),
 (1177, 140, DATEADD(DAY, -7, @Hom), 3, 0, NULL),
 (1178, 107, DATEADD(DAY, -7, @Hom), 2, 0, NULL),
 (1179, 107, DATEADD(DAY, -12, @Hom), 2, 0, NULL),
 (1180, 101, DATEADD(DAY, -55, @Hom), 3, 0, NULL),
 (1181, 137, DATEADD(DAY, -63, @Hom), 3, 0, NULL),
 (1182, 155, DATEADD(DAY, -156, @Hom), 2, 0, NULL),
 (1183, 155, DATEADD(DAY, -155, @Hom), 2, 0, NULL),
 (1184, 112, DATEADD(DAY, -53, @Hom), 2, 0, NULL),
 (1185, 112, DATEADD(DAY, -211, @Hom), 3, 0, NULL),
 (1186, 167, DATEADD(DAY, -254, @Hom), 2, 0, NULL),
 (1187, 134, DATEADD(DAY, -68, @Hom), 3, 0, NULL),
 (1188, 126, DATEADD(DAY, -237, @Hom), 2, 0, NULL),
 (1189, 126, DATEADD(DAY, -82, @Hom), 2, 0, NULL),
 (1190, 109, DATEADD(DAY, -52, @Hom), 3, 0, NULL),
 (1191, 157, DATEADD(DAY, -255, @Hom), 3, 0, NULL),
 (1192, 157, DATEADD(DAY, -9, @Hom), 3, 0, NULL),
 (1193, 125, DATEADD(DAY, -82, @Hom), 2, 0, NULL),
 (1194, 144, DATEADD(DAY, -308, @Hom), 2, 0, NULL),
 (1195, 106, DATEADD(DAY, -13, @Hom), 3, 0, NULL),
 (1196, 110, DATEADD(DAY, -168, @Hom), 2, 0, NULL),
 (1197, 151, DATEADD(DAY, -44, @Hom), 3, 0, NULL),
 (1198, 151, DATEADD(DAY, -73, @Hom), 3, 0, NULL),
 (1199, 124, DATEADD(DAY, -46, @Hom), 3, 0, NULL),
 (1200, 124, DATEADD(DAY, -6, @Hom), 2, 0, NULL),
 (1201, 128, DATEADD(DAY, -21, @Hom), 3, 0, NULL),
 (1202, 128, DATEADD(DAY, -139, @Hom), 3, 0, NULL),
 (1203, 133, DATEADD(DAY, -71, @Hom), 3, 0, NULL),
 (1204, 133, DATEADD(DAY, -42, @Hom), 2, 0, NULL),
 (1205, 122, DATEADD(DAY, -23, @Hom), 2, 0, NULL),
 (1206, 135, DATEADD(DAY, -36, @Hom), 3, 0, NULL),
 (1207, 135, DATEADD(DAY, -74, @Hom), 2, 0, NULL),
 (1208, 142, DATEADD(DAY, -44, @Hom), 2, 0, NULL),
 (1209, 123, DATEADD(DAY, -37, @Hom), 2, 0, NULL),
 (1210, 105, DATEADD(DAY, -36, @Hom), 3, 0, NULL),
 (1211, 105, DATEADD(DAY, -52, @Hom), 2, 0, NULL),
 (1212, 118, DATEADD(DAY, -148, @Hom), 2, 0, NULL),
 (1213, 152, DATEADD(DAY, -238, @Hom), 2, 0, NULL),
 (1214, 108, DATEADD(DAY, -79, @Hom), 2, 0, NULL),
 (1215, 149, DATEADD(DAY, -70, @Hom), 3, 0, NULL),
 (1216, 168, DATEADD(DAY, -250, @Hom), 3, 0, NULL),
 (1217, 168, DATEADD(DAY, -43, @Hom), 3, 0, NULL),
 (1218, 160, DATEADD(DAY, -37, @Hom), 3, 0, NULL),
 (1219, 182, DATEADD(DAY, -81, @Hom), 3, 0, NULL),
 (1220, 182, DATEADD(DAY, -82, @Hom), 2, 0, NULL),
 (1221, 187, DATEADD(DAY, -16, @Hom), 3, 0, NULL),
 (1222, 187, DATEADD(DAY, -68, @Hom), 3, 0, NULL),
 (1223, 188, DATEADD(DAY, -69, @Hom), 2, 0, NULL),
 (1224, 178, DATEADD(DAY, -81, @Hom), 3, 0, NULL),
 (1225, 178, DATEADD(DAY, -80, @Hom), 2, 0, NULL),
 (1226, 192, DATEADD(DAY, -40, @Hom), 2, 0, NULL),
 (1227, 172, DATEADD(DAY, -78, @Hom), 2, 0, NULL),
 (1228, 193, DATEADD(DAY, -70, @Hom), 2, 0, NULL),
 (1229, 179, DATEADD(DAY, -3, @Hom), 2, 0, NULL),
 (1230, 179, DATEADD(DAY, -36, @Hom), 2, 0, NULL),
 (1231, 181, DATEADD(DAY, -63, @Hom), 2, 0, NULL),
 (1232, 173, DATEADD(DAY, -294, @Hom), 2, 0, NULL),
 (1233, 173, DATEADD(DAY, -48, @Hom), 2, 0, NULL),
 (1234, 176, DATEADD(DAY, -82, @Hom), 3, 0, NULL),
 (1235, 176, DATEADD(DAY, -36, @Hom), 2, 0, NULL),
 (1236, 184, DATEADD(DAY, -53, @Hom), 3, 0, NULL),
 (1237, 104, DATEADD(DAY, -79, @Hom), 2, 0, NULL),
 (1238, 145, DATEADD(DAY, -195, @Hom), 3, 0, NULL),
 (1239, 103, DATEADD(DAY, -98, @Hom), 3, 0, NULL),
 (1240, 162, DATEADD(DAY, -108, @Hom), 3, 0, NULL),
 (1241, 143, DATEADD(DAY, -260, @Hom), 2, 0, NULL),
 (1242, 130, DATEADD(DAY, -90, @Hom), 2, 0, NULL),
 (1243, 116, DATEADD(DAY, -280, @Hom), 3, 0, NULL),
 (1244, 161, DATEADD(DAY, -47, @Hom), 3, 0, NULL),
 (1245, 190, DATEADD(DAY, -236, @Hom), 3, 0, NULL),
 (1246, 193, DATEADD(DAY, -74, @Hom), 3, 0, NULL),
 (1247, 177, DATEADD(DAY, -222, @Hom), 2, 0, NULL),
 (1248, 171, DATEADD(DAY, -25, @Hom), 2, 0, NULL),
 (1249, 171, DATEADD(DAY, -7, @Hom), 2, 0, NULL),
 (1250, 171, DATEADD(DAY, -15, @Hom), 3, 0, NULL),
 (1251, 171, DATEADD(DAY, -9, @Hom), 3, 0, NULL),
 (1252, 172, DATEADD(DAY, -25, @Hom), 2, 0, NULL),
 (1253, 172, DATEADD(DAY, -3, @Hom), 3, 0, NULL),
 (1254, 172, DATEADD(DAY, -19, @Hom), 3, 0, NULL),
 (1255, 172, DATEADD(DAY, -8, @Hom), 2, 1, 1),
 (1256, 124, DATEADD(DAY, -182, @Hom), 3, 0, NULL),
 (1257, 110, DATEADD(DAY, -181, @Hom), 2, 0, NULL),
 (1258, 126, DATEADD(DAY, -199, @Hom), 2, 0, NULL),
 (1259, 136, DATEADD(DAY, -186, @Hom), 2, 0, NULL),
 (1260, 129, DATEADD(DAY, -185, @Hom), 3, 0, NULL),
 (1261, 107, DATEADD(DAY, -184, @Hom), 2, 0, NULL),
 (1262, 168, DATEADD(DAY, -192, @Hom), 2, 0, NULL),
 (1263, 103, DATEADD(DAY, -184, @Hom), 2, 0, NULL),
 (1264, 186, DATEADD(DAY, -186, @Hom), 3, 0, NULL),
 (1265, 101, DATEADD(DAY, -98, @Hom), 2, 0, NULL),
 (1266, 160, DATEADD(DAY, -58, @Hom), 3, 0, NULL),
 (1267, 109, DATEADD(DAY, -87, @Hom), 2, 0, NULL),
 (1268, 156, DATEADD(DAY, -94, @Hom), 2, 0, NULL),
 (1269, 129, DATEADD(DAY, -162, @Hom), 2, 0, NULL),
 (1270, 104, DATEADD(DAY, -171, @Hom), 3, 0, NULL),
 (1271, 103, DATEADD(DAY, -175, @Hom), 2, 0, NULL),
 (1272, 121, DATEADD(DAY, -170, @Hom), 3, 0, NULL),
 (1273, 138, DATEADD(DAY, -167, @Hom), 2, 0, NULL),
 (1274, 173, DATEADD(DAY, -174, @Hom), 2, 0, NULL),
 (1275, 191, DATEADD(DAY, -200, @Hom), 3, 0, NULL),
 (1276, 178, DATEADD(DAY, -201, @Hom), 2, 0, NULL);
SET IDENTITY_INSERT PhieuMuon OFF;

/* ---------- Chi tiết mượn (tiền phạt tính lại ở cuối) ---------- */
INSERT ChiTietMuon (MaPhieuMuon, MaDKCB, HanTra, NgayTra, MaNVNhanTra, TinhTrangTra, DaNopPhat) VALUES
 (1001, 'DK00000230', DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom)), DATEADD(DAY, 10, DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom))), 2, 'BINH_THUONG', 1),
 (1001, 'DK00000169', DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom)), DATEADD(DAY, 50, DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom))), 2, 'BINH_THUONG', 1),
 (1002, 'DK00000554', DATEADD(MONTH, 6, DATEADD(DAY, -258, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -258, @Hom))), 2, 'BINH_THUONG', 1),
 (1003, 'DK00000295', DATEADD(MONTH, 6, DATEADD(DAY, -301, @Hom)), DATEADD(DAY, 7, DATEADD(MONTH, 6, DATEADD(DAY, -301, @Hom))), 2, 'BINH_THUONG', 1),
 (1004, 'DK00000397', DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom)), DATEADD(DAY, 17, DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom))), 3, 'BINH_THUONG', 1),
 (1004, 'DK00000386', DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom))), 2, 'BINH_THUONG', 1),
 (1004, 'DK00000378', DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom))), 3, 'BINH_THUONG', 1),
 (1005, 'DK00000802', DATEADD(MONTH, 2, DATEADD(DAY, -217, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 2, DATEADD(DAY, -217, @Hom))), 2, 'BINH_THUONG', 1),
 (1005, 'DK00000412', DATEADD(MONTH, 6, DATEADD(DAY, -217, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -217, @Hom))), 2, 'BINH_THUONG', 1),
 (1006, 'DK00000717', DATEADD(MONTH, 1, DATEADD(DAY, -109, @Hom)), DATEADD(DAY, 4, DATEADD(MONTH, 1, DATEADD(DAY, -109, @Hom))), 3, 'BINH_THUONG', 1),
 (1007, 'DK00000413', DATEADD(MONTH, 6, DATEADD(DAY, -403, @Hom)), DATEADD(DAY, 32, DATEADD(MONTH, 6, DATEADD(DAY, -403, @Hom))), 2, 'BINH_THUONG', 1),
 (1008, 'DK00000483', DATEADD(MONTH, 6, DATEADD(DAY, -175, @Hom)), DATEADD(DAY, -15, DATEADD(MONTH, 6, DATEADD(DAY, -175, @Hom))), 3, 'BINH_THUONG', 1),
 (1008, 'DK00000400', DATEADD(MONTH, 6, DATEADD(DAY, -175, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 6, DATEADD(DAY, -175, @Hom))), 2, 'BINH_THUONG', 1),
 (1009, 'DK00000756', DATEADD(MONTH, 2, DATEADD(DAY, -96, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 2, DATEADD(DAY, -96, @Hom))), 2, 'BINH_THUONG', 1),
 (1010, 'DK00000407', DATEADD(MONTH, 6, DATEADD(DAY, -170, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 6, DATEADD(DAY, -170, @Hom))), 2, 'BINH_THUONG', 1),
 (1011, 'DK00000681', DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), DATEADD(DAY, 7, DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom))), 3, 'BINH_THUONG', 1),
 (1012, 'DK00000829', DATEADD(MONTH, 1, DATEADD(DAY, -65, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 1, DATEADD(DAY, -65, @Hom))), 3, 'BINH_THUONG', 1),
 (1013, 'DK00000656', DATEADD(MONTH, 1, DATEADD(DAY, -151, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 1, DATEADD(DAY, -151, @Hom))), 3, 'BINH_THUONG', 1),
 (1013, 'DK00000663', DATEADD(MONTH, 2, DATEADD(DAY, -151, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 2, DATEADD(DAY, -151, @Hom))), 2, 'BINH_THUONG', 1),
 (1014, 'DK00000828', DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom))), 2, 'BINH_THUONG', 1),
 (1014, 'DK00000768', DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom))), 3, 'BINH_THUONG', 1),
 (1015, 'DK00000515', DATEADD(MONTH, 6, DATEADD(DAY, -407, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 6, DATEADD(DAY, -407, @Hom))), 3, 'BINH_THUONG', 1),
 (1016, 'DK00000592', DATEADD(MONTH, 6, DATEADD(DAY, -256, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 6, DATEADD(DAY, -256, @Hom))), 2, 'BINH_THUONG', 1),
 (1016, 'DK00000446', DATEADD(MONTH, 6, DATEADD(DAY, -256, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -256, @Hom))), 3, 'BINH_THUONG', 1),
 (1017, 'DK00000314', DATEADD(MONTH, 6, DATEADD(DAY, -385, @Hom)), DATEADD(DAY, 47, DATEADD(MONTH, 6, DATEADD(DAY, -385, @Hom))), 2, 'BINH_THUONG', 1),
 (1017, 'DK00000206', DATEADD(MONTH, 12, DATEADD(DAY, -385, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 12, DATEADD(DAY, -385, @Hom))), 2, 'BINH_THUONG', 1),
 (1018, 'DK00000457', DATEADD(MONTH, 6, DATEADD(DAY, -408, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 6, DATEADD(DAY, -408, @Hom))), 2, 'BINH_THUONG', 1),
 (1019, 'DK00000525', DATEADD(MONTH, 12, DATEADD(DAY, -390, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 12, DATEADD(DAY, -390, @Hom))), 2, 'BINH_THUONG', 1),
 (1019, 'DK00000534', DATEADD(MONTH, 6, DATEADD(DAY, -390, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 6, DATEADD(DAY, -390, @Hom))), 3, 'BINH_THUONG', 1),
 (1020, 'DK00000714', DATEADD(MONTH, 1, DATEADD(DAY, -104, @Hom)), DATEADD(DAY, 13, DATEADD(MONTH, 1, DATEADD(DAY, -104, @Hom))), 2, 'BINH_THUONG', 1),
 (1020, 'DK00000736', DATEADD(MONTH, 1, DATEADD(DAY, -104, @Hom)), DATEADD(DAY, 5, DATEADD(MONTH, 1, DATEADD(DAY, -104, @Hom))), 2, 'BINH_THUONG', 1),
 (1021, 'DK00000639', DATEADD(MONTH, 1, DATEADD(DAY, -108, @Hom)), DATEADD(DAY, 33, DATEADD(MONTH, 1, DATEADD(DAY, -108, @Hom))), 3, 'BINH_THUONG', 1),
 (1022, 'DK00000146', DATEADD(MONTH, 6, DATEADD(DAY, -180, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 6, DATEADD(DAY, -180, @Hom))), 2, 'BINH_THUONG', 1),
 (1022, 'DK00000524', DATEADD(MONTH, 6, DATEADD(DAY, -180, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 6, DATEADD(DAY, -180, @Hom))), 3, 'BINH_THUONG', 1),
 (1023, 'DK00000128', DATEADD(MONTH, 12, DATEADD(DAY, -398, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 12, DATEADD(DAY, -398, @Hom))), 2, 'BINH_THUONG', 1),
 (1023, 'DK00000419', DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom)), DATEADD(DAY, 39, DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom))), 2, 'BINH_THUONG', 1),
 (1023, 'DK00000240', DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom))), 2, 'BINH_THUONG', 1),
 (1024, 'DK00000778', DATEADD(MONTH, 1, DATEADD(DAY, -390, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 1, DATEADD(DAY, -390, @Hom))), 2, 'BINH_THUONG', 1),
 (1025, 'DK00000388', DATEADD(MONTH, 6, DATEADD(DAY, -284, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -284, @Hom))), 2, 'BINH_THUONG', 1),
 (1026, 'DK00000540', DATEADD(MONTH, 6, DATEADD(DAY, -286, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -286, @Hom))), 2, 'BINH_THUONG', 1),
 (1027, 'DK00000572', DATEADD(MONTH, 6, DATEADD(DAY, -323, @Hom)), DATEADD(DAY, 19, DATEADD(MONTH, 6, DATEADD(DAY, -323, @Hom))), 3, 'BINH_THUONG', 1),
 (1027, 'DK00000220', DATEADD(MONTH, 6, DATEADD(DAY, -323, @Hom)), DATEADD(DAY, -15, DATEADD(MONTH, 6, DATEADD(DAY, -323, @Hom))), 3, 'BINH_THUONG', 1),
 (1027, 'DK00000619', DATEADD(MONTH, 2, DATEADD(DAY, -323, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 2, DATEADD(DAY, -323, @Hom))), 2, 'BINH_THUONG', 1),
 (1028, 'DK00000764', DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom))), 2, 'BINH_THUONG', 1),
 (1029, 'DK00000766', DATEADD(MONTH, 1, DATEADD(DAY, -290, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 1, DATEADD(DAY, -290, @Hom))), 2, 'BINH_THUONG', 1),
 (1030, 'DK00000742', DATEADD(MONTH, 1, DATEADD(DAY, -133, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -133, @Hom))), 2, 'BINH_THUONG', 1),
 (1031, 'DK00000160', DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom)), DATEADD(DAY, 39, DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom))), 3, 'BINH_THUONG', 1),
 (1031, 'DK00000362', DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom))), 3, 'BINH_THUONG', 1),
 (1031, 'DK00000133', DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 6, DATEADD(DAY, -354, @Hom))), 3, 'BINH_THUONG', 1),
 (1032, 'DK00000793', DATEADD(MONTH, 1, DATEADD(DAY, -197, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 1, DATEADD(DAY, -197, @Hom))), 3, 'BINH_THUONG', 1),
 (1033, 'DK00000140', DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom))), 3, 'BINH_THUONG', 1),
 (1033, 'DK00000291', DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom)), DATEADD(DAY, 27, DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom))), 2, 'BINH_THUONG', 1),
 (1034, 'DK00000634', DATEADD(MONTH, 1, DATEADD(DAY, -416, @Hom)), DATEADD(DAY, 32, DATEADD(MONTH, 1, DATEADD(DAY, -416, @Hom))), 2, 'BINH_THUONG', 1),
 (1034, 'DK00000401', DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom))), 3, 'BINH_THUONG', 1),
 (1034, 'DK00000145', DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom))), 2, 'BINH_THUONG', 1),
 (1035, 'DK00000153', DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom))), 3, 'BINH_THUONG', 1),
 (1035, 'DK00000142', DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom)), DATEADD(DAY, 20, DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom))), 3, 'BINH_THUONG', 1),
 (1036, 'DK00000596', DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom))), 3, 'BINH_THUONG', 1),
 (1036, 'DK00000317', DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom))), 3, 'BINH_THUONG', 1),
 (1036, 'DK00000433', DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom)), DATEADD(DAY, 24, DATEADD(MONTH, 6, DATEADD(DAY, -228, @Hom))), 3, 'BINH_THUONG', 1),
 (1037, 'DK00000308', DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom))), 3, 'BINH_THUONG', 1),
 (1038, 'DK00000718', DATEADD(MONTH, 1, DATEADD(DAY, -111, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -111, @Hom))), 3, 'BINH_THUONG', 1),
 (1039, 'DK00000522', DATEADD(MONTH, 6, DATEADD(DAY, -378, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -378, @Hom))), 2, 'BINH_THUONG', 1),
 (1040, 'DK00000644', DATEADD(MONTH, 1, DATEADD(DAY, -137, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 1, DATEADD(DAY, -137, @Hom))), 3, 'BINH_THUONG', 1),
 (1040, 'DK00000799', DATEADD(MONTH, 1, DATEADD(DAY, -137, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 1, DATEADD(DAY, -137, @Hom))), 3, 'BINH_THUONG', 1),
 (1041, 'DK00000824', DATEADD(MONTH, 1, DATEADD(DAY, -330, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 1, DATEADD(DAY, -330, @Hom))), 3, 'BINH_THUONG', 1),
 (1041, 'DK00000254', DATEADD(MONTH, 6, DATEADD(DAY, -330, @Hom)), DATEADD(DAY, 24, DATEADD(MONTH, 6, DATEADD(DAY, -330, @Hom))), 3, 'BINH_THUONG', 1),
 (1042, 'DK00000301', DATEADD(MONTH, 6, DATEADD(DAY, -376, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 6, DATEADD(DAY, -376, @Hom))), 3, 'BINH_THUONG', 1),
 (1042, 'DK00000162', DATEADD(MONTH, 6, DATEADD(DAY, -376, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 6, DATEADD(DAY, -376, @Hom))), 2, 'BINH_THUONG', 1),
 (1042, 'DK00000755', DATEADD(MONTH, 1, DATEADD(DAY, -376, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 1, DATEADD(DAY, -376, @Hom))), 2, 'BINH_THUONG', 1),
 (1043, 'DK00000565', DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom)), DATEADD(DAY, 19, DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom))), 2, 'BINH_THUONG', 1),
 (1044, 'DK00000420', DATEADD(MONTH, 6, DATEADD(DAY, -275, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 6, DATEADD(DAY, -275, @Hom))), 2, 'BINH_THUONG', 1),
 (1045, 'DK00000745', DATEADD(MONTH, 2, DATEADD(DAY, -357, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 2, DATEADD(DAY, -357, @Hom))), 2, 'BINH_THUONG', 1),
 (1045, 'DK00000271', DATEADD(MONTH, 6, DATEADD(DAY, -357, @Hom)), DATEADD(DAY, 20, DATEADD(MONTH, 6, DATEADD(DAY, -357, @Hom))), 2, 'BINH_THUONG', 1),
 (1045, 'DK00000773', DATEADD(MONTH, 1, DATEADD(DAY, -357, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 1, DATEADD(DAY, -357, @Hom))), 2, 'BINH_THUONG', 1),
 (1046, 'DK00000347', DATEADD(MONTH, 12, DATEADD(DAY, -386, @Hom)), DATEADD(DAY, -22, DATEADD(MONTH, 12, DATEADD(DAY, -386, @Hom))), 3, 'BINH_THUONG', 1),
 (1047, 'DK00000535', DATEADD(MONTH, 6, DATEADD(DAY, -229, @Hom)), DATEADD(DAY, -7, DATEADD(MONTH, 6, DATEADD(DAY, -229, @Hom))), 3, 'BINH_THUONG', 1),
 (1047, 'DK00000113', DATEADD(MONTH, 6, DATEADD(DAY, -229, @Hom)), DATEADD(DAY, -15, DATEADD(MONTH, 6, DATEADD(DAY, -229, @Hom))), 2, 'BINH_THUONG', 1),
 (1048, 'DK00000654', DATEADD(MONTH, 1, DATEADD(DAY, -205, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 1, DATEADD(DAY, -205, @Hom))), 2, 'BINH_THUONG', 1),
 (1049, 'DK00000695', DATEADD(MONTH, 1, DATEADD(DAY, -292, @Hom)), DATEADD(DAY, 50, DATEADD(MONTH, 1, DATEADD(DAY, -292, @Hom))), 3, 'BINH_THUONG', 1),
 (1050, 'DK00000469', DATEADD(MONTH, 6, DATEADD(DAY, -414, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 6, DATEADD(DAY, -414, @Hom))), 2, 'BINH_THUONG', 1),
 (1050, 'DK00000444', DATEADD(MONTH, 6, DATEADD(DAY, -414, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -414, @Hom))), 3, 'BINH_THUONG', 1),
 (1051, 'DK00000523', DATEADD(MONTH, 6, DATEADD(DAY, -300, @Hom)), DATEADD(DAY, 37, DATEADD(MONTH, 6, DATEADD(DAY, -300, @Hom))), 3, 'BINH_THUONG', 1),
 (1052, 'DK00000141', DATEADD(MONTH, 6, DATEADD(DAY, -331, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -331, @Hom))), 3, 'BINH_THUONG', 1),
 (1052, 'DK00000651', DATEADD(MONTH, 1, DATEADD(DAY, -331, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -331, @Hom))), 3, 'BINH_THUONG', 1),
 (1053, 'DK00000202', DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom))), 2, 'BINH_THUONG', 1),
 (1053, 'DK00000364', DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom)), DATEADD(DAY, -19, DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom))), 3, 'BINH_THUONG', 1),
 (1053, 'DK00000149', DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom))), 2, 'BINH_THUONG', 1),
 (1054, 'DK00000770', DATEADD(MONTH, 2, DATEADD(DAY, -389, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 2, DATEADD(DAY, -389, @Hom))), 2, 'BINH_THUONG', 1),
 (1055, 'DK00000812', DATEADD(MONTH, 1, DATEADD(DAY, -196, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 1, DATEADD(DAY, -196, @Hom))), 3, 'BINH_THUONG', 1),
 (1056, 'DK00000453', DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom))), 3, 'BINH_THUONG', 1),
 (1056, 'DK00000725', DATEADD(MONTH, 1, DATEADD(DAY, -205, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 1, DATEADD(DAY, -205, @Hom))), 2, 'BINH_THUONG', 1),
 (1057, 'DK00000661', DATEADD(MONTH, 1, DATEADD(DAY, -135, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 1, DATEADD(DAY, -135, @Hom))), 2, 'BINH_THUONG', 1),
 (1058, 'DK00000616', DATEADD(MONTH, 2, DATEADD(DAY, -169, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 2, DATEADD(DAY, -169, @Hom))), 2, 'BINH_THUONG', 1),
 (1059, 'DK00000713', DATEADD(MONTH, 2, DATEADD(DAY, -261, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 2, DATEADD(DAY, -261, @Hom))), 3, 'BINH_THUONG', 1),
 (1059, 'DK00000148', DATEADD(MONTH, 6, DATEADD(DAY, -261, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -261, @Hom))), 3, 'BINH_THUONG', 1),
 (1060, 'DK00000674', DATEADD(MONTH, 2, DATEADD(DAY, -263, @Hom)), DATEADD(DAY, -22, DATEADD(MONTH, 2, DATEADD(DAY, -263, @Hom))), 2, 'BINH_THUONG', 1),
 (1060, 'DK00000458', DATEADD(MONTH, 6, DATEADD(DAY, -263, @Hom)), DATEADD(DAY, 19, DATEADD(MONTH, 6, DATEADD(DAY, -263, @Hom))), 2, 'BINH_THUONG', 1),
 (1060, 'DK00000359', DATEADD(MONTH, 6, DATEADD(DAY, -263, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -263, @Hom))), 2, 'BINH_THUONG', 1),
 (1061, 'DK00000641', DATEADD(MONTH, 1, DATEADD(DAY, -272, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 1, DATEADD(DAY, -272, @Hom))), 2, 'BINH_THUONG', 1),
 (1062, 'DK00000171', DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 6, DATEADD(DAY, -373, @Hom))), 2, 'BINH_THUONG', 1),
 (1062, 'DK00000753', DATEADD(MONTH, 1, DATEADD(DAY, -373, @Hom)), DATEADD(DAY, -15, DATEADD(MONTH, 1, DATEADD(DAY, -373, @Hom))), 3, 'BINH_THUONG', 1),
 (1063, 'DK00000158', DATEADD(MONTH, 6, DATEADD(DAY, -170, @Hom)), DATEADD(DAY, -25, DATEADD(MONTH, 6, DATEADD(DAY, -170, @Hom))), 2, 'BINH_THUONG', 1),
 (1063, 'DK00000728', DATEADD(MONTH, 2, DATEADD(DAY, -170, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 2, DATEADD(DAY, -170, @Hom))), 3, 'BINH_THUONG', 1),
 (1064, 'DK00000109', DATEADD(MONTH, 6, DATEADD(DAY, -274, @Hom)), DATEADD(DAY, 49, DATEADD(MONTH, 6, DATEADD(DAY, -274, @Hom))), 2, 'BINH_THUONG', 1),
 (1065, 'DK00000205', DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom))), 3, 'BINH_THUONG', 1),
 (1065, 'DK00000330', DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom))), 3, 'BINH_THUONG', 1),
 (1065, 'DK00000184', DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -230, @Hom))), 3, 'BINH_THUONG', 1),
 (1066, 'DK00000680', DATEADD(MONTH, 2, DATEADD(DAY, -370, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 2, DATEADD(DAY, -370, @Hom))), 3, 'BINH_THUONG', 1),
 (1067, 'DK00000569', DATEADD(MONTH, 6, DATEADD(DAY, -410, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 6, DATEADD(DAY, -410, @Hom))), 3, 'BINH_THUONG', 1),
 (1067, 'DK00000696', DATEADD(MONTH, 2, DATEADD(DAY, -410, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 2, DATEADD(DAY, -410, @Hom))), 2, 'BINH_THUONG', 1),
 (1068, 'DK00000210', DATEADD(MONTH, 6, DATEADD(DAY, -395, @Hom)), DATEADD(DAY, 20, DATEADD(MONTH, 6, DATEADD(DAY, -395, @Hom))), 2, 'BINH_THUONG', 1),
 (1068, 'DK00000356', DATEADD(MONTH, 6, DATEADD(DAY, -395, @Hom)), DATEADD(DAY, 32, DATEADD(MONTH, 6, DATEADD(DAY, -395, @Hom))), 2, 'BINH_THUONG', 1),
 (1069, 'DK00000746', DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom))), 3, 'BINH_THUONG', 1),
 (1069, 'DK00000774', DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom)), DATEADD(DAY, 47, DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom))), 2, 'BINH_THUONG', 1),
 (1069, 'DK00000625', DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 1, DATEADD(DAY, -296, @Hom))), 2, 'BINH_THUONG', 1),
 (1070, 'DK00000175', DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom))), 3, 'BINH_THUONG', 1),
 (1070, 'DK00000263', DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom))), 2, 'BINH_THUONG', 1),
 (1071, 'DK00000547', DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom))), 3, 'BINH_THUONG', 1),
 (1071, 'DK00000298', DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom))), 2, 'BINH_THUONG', 1),
 (1072, 'DK00000704', DATEADD(MONTH, 1, DATEADD(DAY, -103, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 1, DATEADD(DAY, -103, @Hom))), 2, 'BINH_THUONG', 1),
 (1073, 'DK00000222', DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom)), DATEADD(DAY, -25, DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom))), 3, 'BINH_THUONG', 1),
 (1073, 'DK00000495', DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom))), 3, 'BINH_THUONG', 1),
 (1074, 'DK00000203', DATEADD(MONTH, 6, DATEADD(DAY, -208, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -208, @Hom))), 2, 'BINH_THUONG', 1),
 (1074, 'DK00000537', DATEADD(MONTH, 6, DATEADD(DAY, -208, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 6, DATEADD(DAY, -208, @Hom))), 2, 'BINH_THUONG', 1),
 (1075, 'DK00000715', DATEADD(MONTH, 2, DATEADD(DAY, -333, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 2, DATEADD(DAY, -333, @Hom))), 2, 'BINH_THUONG', 1),
 (1075, 'DK00000549', DATEADD(MONTH, 6, DATEADD(DAY, -333, @Hom)), DATEADD(DAY, 47, DATEADD(MONTH, 6, DATEADD(DAY, -333, @Hom))), 3, 'BINH_THUONG', 1),
 (1075, 'DK00000484', DATEADD(MONTH, 6, DATEADD(DAY, -333, @Hom)), DATEADD(DAY, 9, DATEADD(MONTH, 6, DATEADD(DAY, -333, @Hom))), 2, 'BINH_THUONG', 1),
 (1076, 'DK00000683', DATEADD(MONTH, 1, DATEADD(DAY, -264, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -264, @Hom))), 3, 'BINH_THUONG', 1),
 (1077, 'DK00000614', DATEADD(MONTH, 2, DATEADD(DAY, -108, @Hom)), DATEADD(DAY, 14, DATEADD(MONTH, 2, DATEADD(DAY, -108, @Hom))), 2, 'BINH_THUONG', 1),
 (1078, 'DK00000216', DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom)), DATEADD(DAY, 5, DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom))), 3, 'BINH_THUONG', 1),
 (1079, 'DK00000266', DATEADD(MONTH, 6, DATEADD(DAY, -164, @Hom)), DATEADD(DAY, -25, DATEADD(MONTH, 6, DATEADD(DAY, -164, @Hom))), 3, 'BINH_THUONG', 1),
 (1080, 'DK00000367', DATEADD(MONTH, 6, DATEADD(DAY, -201, @Hom)), DATEADD(DAY, 4, DATEADD(MONTH, 6, DATEADD(DAY, -201, @Hom))), 2, 'BINH_THUONG', 1),
 (1081, 'DK00000296', DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom)), DATEADD(DAY, 49, DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom))), 3, 'BINH_THUONG', 1),
 (1081, 'DK00000591', DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom))), 3, 'BINH_THUONG', 1),
 (1081, 'DK00000398', DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom))), 3, 'BINH_THUONG', 1),
 (1082, 'DK00000709', DATEADD(MONTH, 2, DATEADD(DAY, -196, @Hom)), DATEADD(DAY, 44, DATEADD(MONTH, 2, DATEADD(DAY, -196, @Hom))), 3, 'BINH_THUONG', 1),
 (1083, 'DK00000462', DATEADD(MONTH, 6, DATEADD(DAY, -198, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -198, @Hom))), 2, 'BINH_THUONG', 1),
 (1084, 'DK00000579', DATEADD(MONTH, 6, DATEADD(DAY, -242, @Hom)), DATEADD(DAY, -11, DATEADD(MONTH, 6, DATEADD(DAY, -242, @Hom))), 3, 'BINH_THUONG', 1),
 (1085, 'DK00000239', DATEADD(MONTH, 6, DATEADD(DAY, -419, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 6, DATEADD(DAY, -419, @Hom))), 3, 'BINH_THUONG', 1),
 (1085, 'DK00000244', DATEADD(MONTH, 6, DATEADD(DAY, -419, @Hom)), DATEADD(DAY, 4, DATEADD(MONTH, 6, DATEADD(DAY, -419, @Hom))), 3, 'BINH_THUONG', 1),
 (1085, 'DK00000622', DATEADD(MONTH, 1, DATEADD(DAY, -419, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 1, DATEADD(DAY, -419, @Hom))), 3, 'BINH_THUONG', 1),
 (1086, 'DK00000818', DATEADD(MONTH, 1, DATEADD(DAY, -149, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 1, DATEADD(DAY, -149, @Hom))), 2, 'BINH_THUONG', 1),
 (1087, 'DK00000595', DATEADD(MONTH, 6, DATEADD(DAY, -234, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 6, DATEADD(DAY, -234, @Hom))), 3, 'BINH_THUONG', 1),
 (1088, 'DK00000652', DATEADD(MONTH, 1, DATEADD(DAY, -391, @Hom)), DATEADD(DAY, 21, DATEADD(MONTH, 1, DATEADD(DAY, -391, @Hom))), 3, 'BINH_THUONG', 1),
 (1088, 'DK00000662', DATEADD(MONTH, 1, DATEADD(DAY, -391, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 1, DATEADD(DAY, -391, @Hom))), 3, 'BINH_THUONG', 1),
 (1088, 'DK00000583', DATEADD(MONTH, 6, DATEADD(DAY, -391, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 6, DATEADD(DAY, -391, @Hom))), 2, 'BINH_THUONG', 1),
 (1089, 'DK00000280', DATEADD(MONTH, 6, DATEADD(DAY, -332, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 6, DATEADD(DAY, -332, @Hom))), 2, 'BINH_THUONG', 1),
 (1090, 'DK00000396', DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 3, 'BINH_THUONG', 1),
 (1090, 'DK00000480', DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 3, 'BINH_THUONG', 1),
 (1090, 'DK00000376', DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 3, 'BINH_THUONG', 1),
 (1091, 'DK00000618', DATEADD(MONTH, 1, DATEADD(DAY, -61, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -61, @Hom))), 2, 'BINH_THUONG', 1),
 (1092, 'DK00000698', DATEADD(MONTH, 2, DATEADD(DAY, -76, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 2, DATEADD(DAY, -76, @Hom))), 2, 'BINH_THUONG', 1),
 (1093, 'DK00000719', DATEADD(MONTH, 1, DATEADD(DAY, -322, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 1, DATEADD(DAY, -322, @Hom))), 2, 'BINH_THUONG', 1),
 (1093, 'DK00000608', DATEADD(MONTH, 6, DATEADD(DAY, -322, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 6, DATEADD(DAY, -322, @Hom))), 3, 'BINH_THUONG', 1),
 (1094, 'DK00000759', DATEADD(MONTH, 2, DATEADD(DAY, -85, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 2, DATEADD(DAY, -85, @Hom))), 2, 'BINH_THUONG', 1),
 (1095, 'DK00000472', DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom))), 3, 'BINH_THUONG', 1),
 (1096, 'DK00000645', DATEADD(MONTH, 1, DATEADD(DAY, -221, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 1, DATEADD(DAY, -221, @Hom))), 3, 'BINH_THUONG', 1),
 (1097, 'DK00000256', DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom)), DATEADD(DAY, 4, DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom))), 3, 'BINH_THUONG', 1),
 (1098, 'DK00000550', DATEADD(MONTH, 12, DATEADD(DAY, -355, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 12, DATEADD(DAY, -355, @Hom))), 2, 'BINH_THUONG', 1),
 (1098, 'DK00000245', DATEADD(MONTH, 6, DATEADD(DAY, -355, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -355, @Hom))), 3, 'BINH_THUONG', 1),
 (1099, 'DK00000621', DATEADD(MONTH, 1, DATEADD(DAY, -221, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 1, DATEADD(DAY, -221, @Hom))), 3, 'BINH_THUONG', 1),
 (1100, 'DK00000346', DATEADD(MONTH, 6, DATEADD(DAY, -411, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -411, @Hom))), 2, 'BINH_THUONG', 1),
 (1100, 'DK00000587', DATEADD(MONTH, 12, DATEADD(DAY, -411, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 12, DATEADD(DAY, -411, @Hom))), 2, 'BINH_THUONG', 1),
 (1101, 'DK00000332', DATEADD(MONTH, 6, DATEADD(DAY, -197, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -197, @Hom))), 2, 'BINH_THUONG', 1),
 (1102, 'DK00000760', DATEADD(MONTH, 1, DATEADD(DAY, -273, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 1, DATEADD(DAY, -273, @Hom))), 2, 'BINH_THUONG', 1),
 (1103, 'DK00000371', DATEADD(MONTH, 6, DATEADD(DAY, -334, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -334, @Hom))), 3, 'BINH_THUONG', 1),
 (1103, 'DK00000673', DATEADD(MONTH, 1, DATEADD(DAY, -334, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -334, @Hom))), 2, 'BINH_THUONG', 1),
 (1104, 'DK00000552', DATEADD(MONTH, 6, DATEADD(DAY, -244, @Hom)), DATEADD(DAY, 9, DATEADD(MONTH, 6, DATEADD(DAY, -244, @Hom))), 3, 'BINH_THUONG', 1),
 (1105, 'DK00000543', DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, 21, DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom))), 3, 'BINH_THUONG', 1),
 (1105, 'DK00000323', DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom))), 2, 'BINH_THUONG', 1),
 (1105, 'DK00000685', DATEADD(MONTH, 1, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 1, DATEADD(DAY, -371, @Hom))), 2, 'BINH_THUONG', 1),
 (1106, 'DK00000707', DATEADD(MONTH, 1, DATEADD(DAY, -241, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -241, @Hom))), 2, 'BINH_THUONG', 1),
 (1107, 'DK00000182', DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom))), 3, 'BINH_THUONG', 1),
 (1107, 'DK00000425', DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom)), DATEADD(DAY, 18, DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom))), 2, 'BINH_THUONG', 1),
 (1107, 'DK00000451', DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom)), DATEADD(DAY, -19, DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom))), 2, 'BINH_THUONG', 1),
 (1108, 'DK00000604', DATEADD(MONTH, 6, DATEADD(DAY, -337, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -337, @Hom))), 2, 'BINH_THUONG', 1),
 (1109, 'DK00000628', DATEADD(MONTH, 1, DATEADD(DAY, -110, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 1, DATEADD(DAY, -110, @Hom))), 2, 'BINH_THUONG', 1),
 (1109, 'DK00000664', DATEADD(MONTH, 2, DATEADD(DAY, -110, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 2, DATEADD(DAY, -110, @Hom))), 3, 'BINH_THUONG', 1),
 (1110, 'DK00000126', DATEADD(MONTH, 6, DATEADD(DAY, -163, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 6, DATEADD(DAY, -163, @Hom))), 3, 'BINH_THUONG', 1),
 (1111, 'DK00000749', DATEADD(MONTH, 1, DATEADD(DAY, -367, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 1, DATEADD(DAY, -367, @Hom))), 2, 'BINH_THUONG', 1),
 (1111, 'DK00000101', DATEADD(MONTH, 12, DATEADD(DAY, -367, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 12, DATEADD(DAY, -367, @Hom))), 2, 'BINH_THUONG', 1),
 (1112, 'DK00000307', DATEADD(MONTH, 6, DATEADD(DAY, -290, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -290, @Hom))), 2, 'BINH_THUONG', 1),
 (1113, 'DK00000235', DATEADD(MONTH, 6, DATEADD(DAY, -196, @Hom)), DATEADD(DAY, 9, DATEADD(MONTH, 6, DATEADD(DAY, -196, @Hom))), 3, 'BINH_THUONG', 1),
 (1114, 'DK00000355', DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom)), DATEADD(DAY, 28, DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom))), 3, 'BINH_THUONG', 1),
 (1115, 'DK00000562', DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom)), DATEADD(DAY, 9, DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom))), 2, 'BINH_THUONG', 1),
 (1115, 'DK00000345', DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom))), 2, 'BINH_THUONG', 1),
 (1116, 'DK00000213', DATEADD(MONTH, 6, DATEADD(DAY, -384, @Hom)), DATEADD(DAY, 39, DATEADD(MONTH, 6, DATEADD(DAY, -384, @Hom))), 2, 'BINH_THUONG', 1),
 (1116, 'DK00000491', DATEADD(MONTH, 6, DATEADD(DAY, -384, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 6, DATEADD(DAY, -384, @Hom))), 2, 'BINH_THUONG', 1),
 (1117, 'DK00000506', DATEADD(MONTH, 12, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 12, DATEADD(DAY, -387, @Hom))), 2, 'BINH_THUONG', 1),
 (1118, 'DK00000727', DATEADD(MONTH, 1, DATEADD(DAY, -419, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 1, DATEADD(DAY, -419, @Hom))), 2, 'BINH_THUONG', 1),
 (1119, 'DK00000304', DATEADD(MONTH, 6, DATEADD(DAY, -392, @Hom)), DATEADD(DAY, 27, DATEADD(MONTH, 6, DATEADD(DAY, -392, @Hom))), 2, 'BINH_THUONG', 1),
 (1120, 'DK00000338', DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom)), DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom))), 3, 'BINH_THUONG', 1),
 (1121, 'DK00000151', DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom)), DATEADD(DAY, 46, DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom))), 3, 'BINH_THUONG', 1),
 (1122, 'DK00000227', DATEADD(MONTH, 6, DATEADD(DAY, -259, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -259, @Hom))), 2, 'BINH_THUONG', 1),
 (1123, 'DK00000193', DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom))), 2, 'BINH_THUONG', 1),
 (1123, 'DK00000612', DATEADD(MONTH, 1, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, 27, DATEADD(MONTH, 1, DATEADD(DAY, -387, @Hom))), 2, 'BINH_THUONG', 1),
 (1124, 'DK00000231', DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom))), 2, 'BINH_THUONG', 1),
 (1124, 'DK00000561', DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom))), 2, 'BINH_THUONG', 1),
 (1124, 'DK00000726', DATEADD(MONTH, 2, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 2, DATEADD(DAY, -305, @Hom))), 2, 'BINH_THUONG', 1),
 (1125, 'DK00000669', DATEADD(MONTH, 1, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 1, DATEADD(DAY, -387, @Hom))), 3, 'BINH_THUONG', 1),
 (1125, 'DK00000437', DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, 48, DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom))), 3, 'BINH_THUONG', 1),
 (1125, 'DK00000499', DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom))), 2, 'BINH_THUONG', 1),
 (1126, 'DK00000825', DATEADD(MONTH, 1, DATEADD(DAY, -133, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 1, DATEADD(DAY, -133, @Hom))), 3, 'BINH_THUONG', 1),
 (1127, 'DK00000319', DATEADD(MONTH, 6, DATEADD(DAY, -295, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 6, DATEADD(DAY, -295, @Hom))), 2, 'BINH_THUONG', 1),
 (1128, 'DK00000597', DATEADD(MONTH, 6, DATEADD(DAY, -242, @Hom)), DATEADD(DAY, -25, DATEADD(MONTH, 6, DATEADD(DAY, -242, @Hom))), 3, 'BINH_THUONG', 1),
 (1128, 'DK00000649', DATEADD(MONTH, 2, DATEADD(DAY, -242, @Hom)), DATEADD(DAY, 48, DATEADD(MONTH, 2, DATEADD(DAY, -242, @Hom))), 3, 'BINH_THUONG', 1),
 (1129, 'DK00000289', DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom))), 3, 'BINH_THUONG', 1),
 (1129, 'DK00000744', DATEADD(MONTH, 1, DATEADD(DAY, -250, @Hom)), DATEADD(DAY, 19, DATEADD(MONTH, 1, DATEADD(DAY, -250, @Hom))), 2, 'BINH_THUONG', 1),
 (1129, 'DK00000575', DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom)), DATEADD(DAY, 12, DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom))), 2, 'BINH_THUONG', 1),
 (1130, 'DK00000850', DATEADD(MONTH, 6, DATEADD(DAY, -290, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -290, @Hom))), 3, 'BINH_THUONG', 1),
 (1131, 'DK00000780', DATEADD(MONTH, 1, DATEADD(DAY, -107, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -107, @Hom))), 2, 'BINH_THUONG', 1),
 (1131, 'DK00000830', DATEADD(MONTH, 1, DATEADD(DAY, -107, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 1, DATEADD(DAY, -107, @Hom))), 3, 'BINH_THUONG', 1),
 (1132, 'DK00000671', DATEADD(MONTH, 2, DATEADD(DAY, -368, @Hom)), DATEADD(DAY, 35, DATEADD(MONTH, 2, DATEADD(DAY, -368, @Hom))), 3, 'BINH_THUONG', 1),
 (1132, 'DK00000366', DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom))), 3, 'BINH_THUONG', 1),
 (1132, 'DK00000326', DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -368, @Hom))), 2, 'BINH_THUONG', 1),
 (1133, 'DK00000754', DATEADD(MONTH, 1, DATEADD(DAY, -130, @Hom)), DATEADD(DAY, -8, DATEADD(MONTH, 1, DATEADD(DAY, -130, @Hom))), 2, 'BINH_THUONG', 1),
 (1134, 'DK00000792', DATEADD(MONTH, 1, DATEADD(DAY, -376, @Hom)), DATEADD(DAY, 38, DATEADD(MONTH, 1, DATEADD(DAY, -376, @Hom))), 2, 'BINH_THUONG', 1),
 (1135, 'DK00000810', DATEADD(MONTH, 1, DATEADD(DAY, -88, @Hom)), DATEADD(DAY, 28, DATEADD(MONTH, 1, DATEADD(DAY, -88, @Hom))), 3, 'BINH_THUONG', 1),
 (1136, 'DK00000261', DATEADD(MONTH, 6, DATEADD(DAY, -315, @Hom)), DATEADD(DAY, 28, DATEADD(MONTH, 6, DATEADD(DAY, -315, @Hom))), 2, 'BINH_THUONG', 1),
 (1137, 'DK00000817', DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom))), 3, 'BINH_THUONG', 1),
 (1137, 'DK00000730', DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom))), 2, 'BINH_THUONG', 1),
 (1138, 'DK00000278', DATEADD(MONTH, 6, DATEADD(DAY, -285, @Hom)), DATEADD(DAY, 44, DATEADD(MONTH, 6, DATEADD(DAY, -285, @Hom))), 2, 'BINH_THUONG', 1),
 (1139, 'DK00000532', DATEADD(MONTH, 6, DATEADD(DAY, -183, @Hom)), DATEADD(DAY, -13, DATEADD(MONTH, 6, DATEADD(DAY, -183, @Hom))), 2, 'BINH_THUONG', 1),
 (1140, 'DK00000380', DATEADD(MONTH, 6, DATEADD(DAY, -282, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -282, @Hom))), 2, 'BINH_THUONG', 1),
 (1141, 'DK00000801', DATEADD(MONTH, 1, DATEADD(DAY, -152, @Hom)), DATEADD(DAY, 18, DATEADD(MONTH, 1, DATEADD(DAY, -152, @Hom))), 2, 'BINH_THUONG', 1),
 (1142, 'DK00000329', DATEADD(MONTH, 6, DATEADD(DAY, -404, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -404, @Hom))), 2, 'BINH_THUONG', 1),
 (1143, 'DK00000615', DATEADD(MONTH, 1, DATEADD(DAY, -413, @Hom)), DATEADD(DAY, -21, DATEADD(MONTH, 1, DATEADD(DAY, -413, @Hom))), 3, 'BINH_THUONG', 1),
 (1144, 'DK00000370', DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom)), DATEADD(DAY, -8, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 2, 'BINH_THUONG', 1),
 (1144, 'DK00000432', DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 2, 'BINH_THUONG', 1),
 (1145, 'DK00000638', DATEADD(MONTH, 2, DATEADD(DAY, -293, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 2, DATEADD(DAY, -293, @Hom))), 2, 'BINH_THUONG', 1),
 (1146, 'DK00000174', DATEADD(MONTH, 6, DATEADD(DAY, -270, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 6, DATEADD(DAY, -270, @Hom))), 3, 'BINH_THUONG', 1),
 (1146, 'DK00000739', DATEADD(MONTH, 2, DATEADD(DAY, -270, @Hom)), DATEADD(DAY, 41, DATEADD(MONTH, 2, DATEADD(DAY, -270, @Hom))), 2, 'BINH_THUONG', 1),
 (1147, 'DK00000373', DATEADD(MONTH, 6, DATEADD(DAY, -203, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 6, DATEADD(DAY, -203, @Hom))), 3, 'BINH_THUONG', 1),
 (1147, 'DK00000122', DATEADD(MONTH, 6, DATEADD(DAY, -203, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 6, DATEADD(DAY, -203, @Hom))), 2, 'BINH_THUONG', 1),
 (1148, 'DK00000790', DATEADD(MONTH, 1, DATEADD(DAY, -177, @Hom)), DATEADD(DAY, 42, DATEADD(MONTH, 1, DATEADD(DAY, -177, @Hom))), 3, 'BINH_THUONG', 1),
 (1149, 'DK00000545', DATEADD(MONTH, 6, DATEADD(DAY, -369, @Hom)), DATEADD(DAY, 43, DATEADD(MONTH, 6, DATEADD(DAY, -369, @Hom))), 3, 'BINH_THUONG', 1),
 (1150, 'DK00000617', DATEADD(MONTH, 1, DATEADD(DAY, -406, @Hom)), DATEADD(DAY, -25, DATEADD(MONTH, 1, DATEADD(DAY, -406, @Hom))), 3, 'BINH_THUONG', 1),
 (1150, 'DK00000238', DATEADD(MONTH, 6, DATEADD(DAY, -406, @Hom)), DATEADD(DAY, -15, DATEADD(MONTH, 6, DATEADD(DAY, -406, @Hom))), 2, 'BINH_THUONG', 1),
 (1151, 'DK00000249', DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom)), DATEADD(DAY, -1, DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom))), 2, 'BINH_THUONG', 1),
 (1152, 'DK00000789', DATEADD(MONTH, 1, DATEADD(DAY, -99, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 1, DATEADD(DAY, -99, @Hom))), 2, 'BINH_THUONG', 1),
 (1153, 'DK00000264', DATEADD(MONTH, 6, DATEADD(DAY, -409, @Hom)), DATEADD(DAY, 14, DATEADD(MONTH, 6, DATEADD(DAY, -409, @Hom))), 2, 'BINH_THUONG', 1),
 (1153, 'DK00000626', DATEADD(MONTH, 1, DATEADD(DAY, -409, @Hom)), DATEADD(DAY, 32, DATEADD(MONTH, 1, DATEADD(DAY, -409, @Hom))), 3, 'BINH_THUONG', 1),
 (1153, 'DK00000348', DATEADD(MONTH, 6, DATEADD(DAY, -409, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 6, DATEADD(DAY, -409, @Hom))), 2, 'BINH_THUONG', 1),
 (1154, 'DK00000447', DATEADD(MONTH, 6, DATEADD(DAY, -288, @Hom)), DATEADD(DAY, 5, DATEADD(MONTH, 6, DATEADD(DAY, -288, @Hom))), 2, 'BINH_THUONG', 1),
 (1154, 'DK00000568', DATEADD(MONTH, 6, DATEADD(DAY, -288, @Hom)), DATEADD(DAY, 9, DATEADD(MONTH, 6, DATEADD(DAY, -288, @Hom))), 2, 'BINH_THUONG', 1),
 (1154, 'DK00000689', DATEADD(MONTH, 2, DATEADD(DAY, -288, @Hom)), DATEADD(DAY, -8, DATEADD(MONTH, 2, DATEADD(DAY, -288, @Hom))), 2, 'BINH_THUONG', 1),
 (1155, 'DK00000711', DATEADD(MONTH, 1, DATEADD(DAY, -365, @Hom)), DATEADD(DAY, 13, DATEADD(MONTH, 1, DATEADD(DAY, -365, @Hom))), 2, 'BINH_THUONG', 1),
 (1156, 'DK00000767', DATEADD(MONTH, 1, DATEADD(DAY, -190, @Hom)), DATEADD(DAY, -4, DATEADD(MONTH, 1, DATEADD(DAY, -190, @Hom))), 3, 'BINH_THUONG', 1),
 (1156, 'DK00000187', DATEADD(MONTH, 6, DATEADD(DAY, -190, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 6, DATEADD(DAY, -190, @Hom))), 3, 'BINH_THUONG', 1),
 (1156, 'DK00000668', DATEADD(MONTH, 2, DATEADD(DAY, -190, @Hom)), DATEADD(DAY, 22, DATEADD(MONTH, 2, DATEADD(DAY, -190, @Hom))), 2, 'BINH_THUONG', 1),
 (1157, 'DK00000797', DATEADD(MONTH, 1, DATEADD(DAY, -194, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -194, @Hom))), 3, 'BINH_THUONG', 1),
 (1157, 'DK00000421', DATEADD(MONTH, 6, DATEADD(DAY, -194, @Hom)), DATEADD(DAY, -16, DATEADD(MONTH, 6, DATEADD(DAY, -194, @Hom))), 2, 'BINH_THUONG', 1),
 (1158, 'DK00000494', DATEADD(MONTH, 6, DATEADD(DAY, -283, @Hom)), DATEADD(DAY, -23, DATEADD(MONTH, 6, DATEADD(DAY, -283, @Hom))), 3, 'BINH_THUONG', 1),
 (1158, 'DK00000833', DATEADD(MONTH, 6, DATEADD(DAY, -283, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 6, DATEADD(DAY, -283, @Hom))), 2, 'BINH_THUONG', 1),
 (1159, 'DK00000427', DATEADD(MONTH, 6, DATEADD(DAY, -340, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 6, DATEADD(DAY, -340, @Hom))), 2, 'BINH_THUONG', 1),
 (1160, 'DK00000363', DATEADD(MONTH, 6, DATEADD(DAY, -388, @Hom)), DATEADD(DAY, 3, DATEADD(MONTH, 6, DATEADD(DAY, -388, @Hom))), 2, 'BINH_THUONG', 1),
 (1160, 'DK00000241', DATEADD(MONTH, 6, DATEADD(DAY, -388, @Hom)), DATEADD(DAY, -7, DATEADD(MONTH, 6, DATEADD(DAY, -388, @Hom))), 2, 'BINH_THUONG', 1),
 (1161, 'DK00000631', DATEADD(MONTH, 1, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 1, DATEADD(DAY, -192, @Hom))), 3, 'BINH_THUONG', 1),
 (1161, 'DK00000180', DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -22, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 3, 'BINH_THUONG', 1),
 (1162, 'DK00000702', DATEADD(MONTH, 1, DATEADD(DAY, -299, @Hom)), DATEADD(DAY, -12, DATEADD(MONTH, 1, DATEADD(DAY, -299, @Hom))), 2, 'BINH_THUONG', 1),
 (1162, 'DK00000399', DATEADD(MONTH, 6, DATEADD(DAY, -299, @Hom)), DATEADD(DAY, 13, DATEADD(MONTH, 6, DATEADD(DAY, -299, @Hom))), 3, 'BINH_THUONG', 1),
 (1163, 'DK00000473', DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom))), 3, 'BINH_THUONG', 1),
 (1163, 'DK00000783', DATEADD(MONTH, 1, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -17, DATEADD(MONTH, 1, DATEADD(DAY, -305, @Hom))), 2, 'BINH_THUONG', 1),
 (1163, 'DK00000854', DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 6, DATEADD(DAY, -305, @Hom))), 3, 'BINH_THUONG', 1),
 (1164, 'DK00000620', DATEADD(MONTH, 1, DATEADD(DAY, -72, @Hom)), DATEADD(DAY, -20, DATEADD(MONTH, 1, DATEADD(DAY, -72, @Hom))), 3, 'BINH_THUONG', 1),
 (1165, 'DK00000139', DATEADD(MONTH, 6, DATEADD(DAY, -218, @Hom)), DATEADD(DAY, -24, DATEADD(MONTH, 6, DATEADD(DAY, -218, @Hom))), 3, 'BINH_THUONG', 1),
 (1166, 'DK00000640', DATEADD(MONTH, 2, DATEADD(DAY, -244, @Hom)), DATEADD(DAY, 37, DATEADD(MONTH, 2, DATEADD(DAY, -244, @Hom))), 2, 'BINH_THUONG', 1),
 (1166, 'DK00000530', DATEADD(MONTH, 6, DATEADD(DAY, -244, @Hom)), DATEADD(DAY, -14, DATEADD(MONTH, 6, DATEADD(DAY, -244, @Hom))), 3, 'BINH_THUONG', 1),
 (1167, 'DK00000819', DATEADD(MONTH, 1, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, -9, DATEADD(MONTH, 1, DATEADD(DAY, -371, @Hom))), 3, 'BINH_THUONG', 1),
 (1167, 'DK00000209', DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, -3, DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom))), 3, 'BINH_THUONG', 1),
 (1167, 'DK00000428', DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom)), DATEADD(DAY, -18, DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom))), 3, 'BINH_THUONG', 1),
 (1168, 'DK00000811', DATEADD(MONTH, 1, DATEADD(DAY, -328, @Hom)), DATEADD(DAY, 37, DATEADD(MONTH, 1, DATEADD(DAY, -328, @Hom))), 3, 'BINH_THUONG', 1),
 (1169, 'DK00000548', DATEADD(MONTH, 6, DATEADD(DAY, -215, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -215, @Hom))), 3, 'BINH_THUONG', 0),
 (1170, 'DK00000379', DATEADD(MONTH, 6, DATEADD(DAY, -202, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -202, @Hom))), 2, 'BINH_THUONG', 0),
 (1171, 'DK00000415', DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom))), 3, 'BINH_THUONG', 0),
 (1172, 'DK00000490', DATEADD(MONTH, 6, DATEADD(DAY, -225, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -225, @Hom))), 3, 'BINH_THUONG', 0),
 (1173, 'DK00000500', DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -210, @Hom))), 3, 'BINH_THUONG', 0),
 (1174, 'DK00000236', DATEADD(MONTH, 6, DATEADD(DAY, -247, @Hom)), DATEADD(DAY, 44, DATEADD(MONTH, 6, DATEADD(DAY, -247, @Hom))), 3, 'BINH_THUONG', 0),
 (1175, 'DK00000368', DATEADD(MONTH, 6, DATEADD(DAY, -207, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -207, @Hom))), 3, 'BINH_THUONG', 0),
 (1176, 'DK00000292', DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom)), DATEADD(DAY, 15, DATEADD(MONTH, 6, DATEADD(DAY, -205, @Hom))), 3, 'BINH_THUONG', 0),
 (1177, 'DK00000533', DATEADD(MONTH, 6, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1177, 'DK00000159', DATEADD(MONTH, 6, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1178, 'DK00000643', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1179, 'DK00000700', DATEADD(MONTH, 1, DATEADD(DAY, -12, @Hom)), NULL, NULL, NULL, 0),
 (1179, 'DK00000757', DATEADD(MONTH, 1, DATEADD(DAY, -12, @Hom)), NULL, NULL, NULL, 0),
 (1179, 'DK00000627', DATEADD(MONTH, 1, DATEADD(DAY, -12, @Hom)), NULL, NULL, NULL, 0),
 (1180, 'DK00000218', DATEADD(MONTH, 6, DATEADD(DAY, -55, @Hom)), NULL, NULL, NULL, 0),
 (1181, 'DK00000571', DATEADD(MONTH, 6, DATEADD(DAY, -63, @Hom)), NULL, NULL, NULL, 0),
 (1182, 'DK00000513', DATEADD(MONTH, 6, DATEADD(DAY, -156, @Hom)), NULL, NULL, NULL, 0),
 (1182, 'DK00000431', DATEADD(MONTH, 6, DATEADD(DAY, -156, @Hom)), NULL, NULL, NULL, 0),
 (1183, 'DK00000470', DATEADD(MONTH, 6, DATEADD(DAY, -155, @Hom)), NULL, NULL, NULL, 0),
 (1183, 'DK00000408', DATEADD(MONTH, 6, DATEADD(DAY, -155, @Hom)), NULL, NULL, NULL, 0),
 (1184, 'DK00000682', DATEADD(MONTH, 2, DATEADD(DAY, -53, @Hom)), NULL, NULL, NULL, 0),
 (1185, 'DK00000268', DATEADD(MONTH, 12, DATEADD(DAY, -211, @Hom)), NULL, NULL, NULL, 0),
 (1186, 'DK00000135', DATEADD(MONTH, 12, DATEADD(DAY, -254, @Hom)), NULL, NULL, NULL, 0),
 (1187, 'DK00000557', DATEADD(MONTH, 6, DATEADD(DAY, -68, @Hom)), NULL, NULL, NULL, 0),
 (1187, 'DK00000219', DATEADD(MONTH, 6, DATEADD(DAY, -68, @Hom)), NULL, NULL, NULL, 0),
 (1188, 'DK00000315', DATEADD(MONTH, 12, DATEADD(DAY, -237, @Hom)), NULL, NULL, NULL, 0),
 (1189, 'DK00000623', DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), NULL, NULL, NULL, 0);
INSERT ChiTietMuon (MaPhieuMuon, MaDKCB, HanTra, NgayTra, MaNVNhanTra, TinhTrangTra, DaNopPhat) VALUES
 (1190, 'DK00000610', DATEADD(MONTH, 2, DATEADD(DAY, -52, @Hom)), NULL, NULL, NULL, 0),
 (1191, 'DK00000511', DATEADD(MONTH, 12, DATEADD(DAY, -255, @Hom)), NULL, NULL, NULL, 0),
 (1192, 'DK00000720', DATEADD(MONTH, 1, DATEADD(DAY, -9, @Hom)), NULL, NULL, NULL, 0),
 (1193, 'DK00000701', DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), NULL, NULL, NULL, 0),
 (1194, 'DK00000242', DATEADD(MONTH, 12, DATEADD(DAY, -308, @Hom)), NULL, NULL, NULL, 0),
 (1195, 'DK00000826', DATEADD(MONTH, 1, DATEADD(DAY, -13, @Hom)), NULL, NULL, NULL, 0),
 (1195, 'DK00000761', DATEADD(MONTH, 1, DATEADD(DAY, -13, @Hom)), NULL, NULL, NULL, 0),
 (1195, 'DK00000684', DATEADD(MONTH, 1, DATEADD(DAY, -13, @Hom)), NULL, NULL, NULL, 0),
 (1196, 'DK00000501', DATEADD(MONTH, 6, DATEADD(DAY, -168, @Hom)), NULL, NULL, NULL, 0),
 (1196, 'DK00000558', DATEADD(MONTH, 6, DATEADD(DAY, -168, @Hom)), NULL, NULL, NULL, 0),
 (1196, 'DK00000337', DATEADD(MONTH, 6, DATEADD(DAY, -168, @Hom)), NULL, NULL, NULL, 0),
 (1197, 'DK00000691', DATEADD(MONTH, 2, DATEADD(DAY, -44, @Hom)), NULL, NULL, NULL, 0),
 (1198, 'DK00000672', DATEADD(MONTH, 3, DATEADD(DAY, -73, @Hom)), NULL, NULL, NULL, 0),
 (1199, 'DK00000624', DATEADD(MONTH, 2, DATEADD(DAY, -46, @Hom)), NULL, NULL, NULL, 0),
 (1200, 'DK00000653', DATEADD(MONTH, 1, DATEADD(DAY, -6, @Hom)), NULL, NULL, NULL, 0),
 (1200, 'DK00000758', DATEADD(MONTH, 1, DATEADD(DAY, -6, @Hom)), NULL, NULL, NULL, 0),
 (1201, 'DK00000650', DATEADD(MONTH, 1, DATEADD(DAY, -21, @Hom)), NULL, NULL, NULL, 0),
 (1202, 'DK00000170', DATEADD(MONTH, 6, DATEADD(DAY, -139, @Hom)), NULL, NULL, NULL, 0),
 (1202, 'DK00000440', DATEADD(MONTH, 6, DATEADD(DAY, -139, @Hom)), NULL, NULL, NULL, 0),
 (1203, 'DK00000648', DATEADD(MONTH, 3, DATEADD(DAY, -71, @Hom)), NULL, NULL, NULL, 0),
 (1204, 'DK00000784', DATEADD(MONTH, 2, DATEADD(DAY, -42, @Hom)), NULL, NULL, NULL, 0),
 (1205, 'DK00000687', DATEADD(MONTH, 1, DATEADD(DAY, -23, @Hom)), NULL, NULL, NULL, 0),
 (1205, 'DK00000821', DATEADD(MONTH, 1, DATEADD(DAY, -23, @Hom)), NULL, NULL, NULL, 0),
 (1205, 'DK00000697', DATEADD(MONTH, 1, DATEADD(DAY, -23, @Hom)), NULL, NULL, NULL, 0),
 (1206, 'DK00000699', DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), NULL, NULL, NULL, 0),
 (1207, 'DK00000322', DATEADD(MONTH, 6, DATEADD(DAY, -74, @Hom)), NULL, NULL, NULL, 0),
 (1208, 'DK00000632', DATEADD(MONTH, 2, DATEADD(DAY, -44, @Hom)), NULL, NULL, NULL, 0),
 (1209, 'DK00000786', DATEADD(MONTH, 2, DATEADD(DAY, -37, @Hom)), NULL, NULL, NULL, 0),
 (1210, 'DK00000677', DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), NULL, NULL, NULL, 0),
 (1211, 'DK00000748', DATEADD(MONTH, 2, DATEADD(DAY, -52, @Hom)), NULL, NULL, NULL, 0),
 (1212, 'DK00000474', DATEADD(MONTH, 6, DATEADD(DAY, -148, @Hom)), NULL, NULL, NULL, 0),
 (1212, 'DK00000392', DATEADD(MONTH, 6, DATEADD(DAY, -148, @Hom)), NULL, NULL, NULL, 0),
 (1213, 'DK00000385', DATEADD(MONTH, 12, DATEADD(DAY, -238, @Hom)), NULL, NULL, NULL, 0),
 (1214, 'DK00000688', DATEADD(MONTH, 3, DATEADD(DAY, -79, @Hom)), NULL, NULL, NULL, 0),
 (1215, 'DK00000762', DATEADD(MONTH, 3, DATEADD(DAY, -70, @Hom)), NULL, NULL, NULL, 0),
 (1216, 'DK00000163', DATEADD(MONTH, 12, DATEADD(DAY, -250, @Hom)), NULL, NULL, NULL, 0),
 (1217, 'DK00000676', DATEADD(MONTH, 2, DATEADD(DAY, -43, @Hom)), NULL, NULL, NULL, 0),
 (1218, 'DK00000284', DATEADD(MONTH, 6, DATEADD(DAY, -37, @Hom)), NULL, NULL, NULL, 0),
 (1218, 'DK00000512', DATEADD(MONTH, 6, DATEADD(DAY, -37, @Hom)), NULL, NULL, NULL, 0),
 (1219, 'DK00000729', DATEADD(MONTH, 3, DATEADD(DAY, -81, @Hom)), NULL, NULL, NULL, 0),
 (1220, 'DK00000732', DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), NULL, NULL, NULL, 0),
 (1221, 'DK00000849', DATEADD(MONTH, 6, DATEADD(DAY, -16, @Hom)), NULL, NULL, NULL, 0),
 (1222, 'DK00000693', DATEADD(MONTH, 3, DATEADD(DAY, -68, @Hom)), NULL, NULL, NULL, 0),
 (1223, 'DK00000844', DATEADD(MONTH, 6, DATEADD(DAY, -69, @Hom)), NULL, NULL, NULL, 0),
 (1223, 'DK00000590', DATEADD(MONTH, 6, DATEADD(DAY, -69, @Hom)), NULL, NULL, NULL, 0),
 (1223, 'DK00000845', DATEADD(MONTH, 6, DATEADD(DAY, -69, @Hom)), NULL, NULL, NULL, 0),
 (1224, 'DK00000735', DATEADD(MONTH, 3, DATEADD(DAY, -81, @Hom)), NULL, NULL, NULL, 0),
 (1225, 'DK00000851', DATEADD(MONTH, 6, DATEADD(DAY, -80, @Hom)), NULL, NULL, NULL, 0),
 (1226, 'DK00000724', DATEADD(MONTH, 2, DATEADD(DAY, -40, @Hom)), NULL, NULL, NULL, 0),
 (1227, 'DK00000686', DATEADD(MONTH, 3, DATEADD(DAY, -78, @Hom)), NULL, NULL, NULL, 0),
 (1228, 'DK00000658', DATEADD(MONTH, 3, DATEADD(DAY, -70, @Hom)), NULL, NULL, NULL, 0),
 (1229, 'DK00000738', DATEADD(MONTH, 1, DATEADD(DAY, -3, @Hom)), NULL, NULL, NULL, 0),
 (1230, 'DK00000781', DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), NULL, NULL, NULL, 0),
 (1231, 'DK00000485', DATEADD(MONTH, 6, DATEADD(DAY, -63, @Hom)), NULL, NULL, NULL, 0),
 (1231, 'DK00000125', DATEADD(MONTH, 6, DATEADD(DAY, -63, @Hom)), NULL, NULL, NULL, 0),
 (1232, 'DK00000119', DATEADD(MONTH, 12, DATEADD(DAY, -294, @Hom)), NULL, NULL, NULL, 0),
 (1233, 'DK00000857', DATEADD(MONTH, 6, DATEADD(DAY, -48, @Hom)), NULL, NULL, NULL, 0),
 (1233, 'DK00000588', DATEADD(MONTH, 6, DATEADD(DAY, -48, @Hom)), NULL, NULL, NULL, 0),
 (1233, 'DK00000847', DATEADD(MONTH, 6, DATEADD(DAY, -48, @Hom)), NULL, NULL, NULL, 0),
 (1234, 'DK00000775', DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), NULL, NULL, NULL, 0),
 (1235, 'DK00000734', DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), NULL, NULL, NULL, 0),
 (1236, 'DK00000785', DATEADD(MONTH, 2, DATEADD(DAY, -53, @Hom)), NULL, NULL, NULL, 0),
 (1237, 'DK00000703', DATEADD(MONTH, 1, DATEADD(DAY, -79, @Hom)), NULL, NULL, NULL, 0),
 (1238, 'DK00000573', DATEADD(MONTH, 6, DATEADD(DAY, -195, @Hom)), NULL, NULL, NULL, 0),
 (1239, 'DK00000646', DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom)), NULL, NULL, NULL, 0),
 (1240, 'DK00000806', DATEADD(MONTH, 1, DATEADD(DAY, -108, @Hom)), NULL, NULL, NULL, 0),
 (1241, 'DK00000157', DATEADD(MONTH, 6, DATEADD(DAY, -260, @Hom)), NULL, NULL, NULL, 0),
 (1242, 'DK00000740', DATEADD(MONTH, 1, DATEADD(DAY, -90, @Hom)), NULL, NULL, NULL, 0),
 (1243, 'DK00000438', DATEADD(MONTH, 6, DATEADD(DAY, -280, @Hom)), NULL, NULL, NULL, 0),
 (1244, 'DK00000737', DATEADD(MONTH, 1, DATEADD(DAY, -47, @Hom)), NULL, NULL, NULL, 0),
 (1245, 'DK00000546', DATEADD(MONTH, 6, DATEADD(DAY, -236, @Hom)), NULL, NULL, NULL, 0),
 (1246, 'DK00000803', DATEADD(MONTH, 1, DATEADD(DAY, -74, @Hom)), NULL, NULL, NULL, 0),
 (1247, 'DK00000147', DATEADD(MONTH, 6, DATEADD(DAY, -222, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000794', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000705', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000665', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000808', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000706', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1248, 'DK00000822', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1249, 'DK00000815', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1249, 'DK00000796', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1249, 'DK00000782', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1249, 'DK00000809', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1249, 'DK00000722', DATEADD(MONTH, 1, DATEADD(DAY, -7, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000820', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000721', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000765', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000816', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000637', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000659', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000690', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1250, 'DK00000635', DATEADD(MONTH, 1, DATEADD(DAY, -15, @Hom)), NULL, NULL, NULL, 0),
 (1251, 'DK00000692', DATEADD(MONTH, 1, DATEADD(DAY, -9, @Hom)), NULL, NULL, NULL, 0),
 (1252, 'DK00000633', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1252, 'DK00000743', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1252, 'DK00000667', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1252, 'DK00000636', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1252, 'DK00000769', DATEADD(MONTH, 1, DATEADD(DAY, -25, @Hom)), NULL, NULL, NULL, 0),
 (1253, 'DK00000629', DATEADD(MONTH, 1, DATEADD(DAY, -3, @Hom)), NULL, NULL, NULL, 0),
 (1253, 'DK00000763', DATEADD(MONTH, 1, DATEADD(DAY, -3, @Hom)), NULL, NULL, NULL, 0),
 (1253, 'DK00000827', DATEADD(MONTH, 1, DATEADD(DAY, -3, @Hom)), NULL, NULL, NULL, 0),
 (1253, 'DK00000678', DATEADD(MONTH, 1, DATEADD(DAY, -3, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000752', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000788', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000823', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000750', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000613', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000712', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000807', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1254, 'DK00000798', DATEADD(MONTH, 1, DATEADD(DAY, -19, @Hom)), NULL, NULL, NULL, 0),
 (1255, 'DK00000747', DATEADD(MONTH, 1, DATEADD(DAY, -8, @Hom)), NULL, NULL, NULL, 0),
 (1255, 'DK00000642', DATEADD(MONTH, 1, DATEADD(DAY, -8, @Hom)), NULL, NULL, NULL, 0),
 (1255, 'DK00000657', DATEADD(MONTH, 1, DATEADD(DAY, -8, @Hom)), NULL, NULL, NULL, 0),
 (1255, 'DK00000831', DATEADD(MONTH, 1, DATEADD(DAY, -8, @Hom)), NULL, NULL, NULL, 0),
 (1255, 'DK00000630', DATEADD(MONTH, 1, DATEADD(DAY, -8, @Hom)), NULL, NULL, NULL, 0),
 (1256, 'DK00000114', DATEADD(MONTH, 6, DATEADD(DAY, -182, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -182, @Hom))), 2, 'HONG_TRANG', 1),
 (1257, 'DK00000519', DATEADD(MONTH, 6, DATEADD(DAY, -181, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -181, @Hom))), 2, 'HONG_TRANG', 1),
 (1258, 'DK00000269', DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom))), 3, 'HONG_TRANG', 1),
 (1259, 'DK00000393', DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom))), 3, 'HONG_TRANG', 1),
 (1260, 'DK00000394', DATEADD(MONTH, 6, DATEADD(DAY, -185, @Hom)), DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -185, @Hom))), 3, 'HONG_TRANG', 1),
 (1261, 'DK00000517', DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 2, 'HONG_BIA', 1),
 (1262, 'DK00000130', DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 3, 'HONG_BIA', 1),
 (1263, 'DK00000529', DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 3, 'HONG_BIA', 1),
 (1264, 'DK00000389', DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom)), DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom))), 2, 'HONG_BIA', 1),
 (1265, 'DK00000660', DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom))), 2, 'MAT', 1),
 (1266, 'DK00000611', DATEADD(MONTH, 1, DATEADD(DAY, -58, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -58, @Hom))), 3, 'MAT', 1),
 (1267, 'DK00000751', DATEADD(MONTH, 1, DATEADD(DAY, -87, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -87, @Hom))), 2, 'MAT', 1),
 (1268, 'DK00000675', DATEADD(MONTH, 1, DATEADD(DAY, -94, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -94, @Hom))), 3, 'MAT', 1),
 (1269, 'DK00000679', DATEADD(MONTH, 1, DATEADD(DAY, -162, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -162, @Hom))), 3, 'MAT', 1),
 (1270, 'DK00000804', DATEADD(MONTH, 1, DATEADD(DAY, -171, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -171, @Hom))), 2, 'MAT', 1),
 (1271, 'DK00000813', DATEADD(MONTH, 1, DATEADD(DAY, -175, @Hom)), DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -175, @Hom))), 3, 'MAT', 1),
 (1272, 'DK00000777', DATEADD(MONTH, 1, DATEADD(DAY, -170, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -170, @Hom))), 3, 'MAT', 1),
 (1273, 'DK00000670', DATEADD(MONTH, 1, DATEADD(DAY, -167, @Hom)), DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -167, @Hom))), 3, 'MAT', 1),
 (1274, 'DK00000716', DATEADD(MONTH, 1, DATEADD(DAY, -174, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -174, @Hom))), 3, 'MAT', 1),
 (1275, 'DK00000836', DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom))), 2, 'MAT', 1),
 (1276, 'DK00000841', DATEADD(MONTH, 6, DATEADD(DAY, -201, @Hom)), DATEADD(DAY, 8, DATEADD(MONTH, 6, DATEADD(DAY, -201, @Hom))), 2, 'MAT', 1);

/* ---------- Gia hạn ---------- */
INSERT GiaHan (MaPhieuMuon, MaDKCB, NgayGiaHan, HanCu, HanMoi, MaNV) VALUES
 (1004, 'DK00000386', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom)), 3),
 (1004, 'DK00000378', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -364, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -364, @Hom)), 2),
 (1005, 'DK00000802', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -217, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -217, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -217, @Hom)), 2),
 (1009, 'DK00000756', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -96, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -96, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -96, @Hom)), 3),
 (1011, 'DK00000681', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), 3),
 (1013, 'DK00000663', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -151, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -151, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -151, @Hom)), 3),
 (1017, 'DK00000206', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -385, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -385, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -385, @Hom)), 2),
 (1019, 'DK00000525', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -390, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -390, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -390, @Hom)), 2),
 (1023, 'DK00000128', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -398, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -398, @Hom)), 3),
 (1027, 'DK00000619', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -323, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -323, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -323, @Hom)), 2),
 (1028, 'DK00000764', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), 2),
 (1033, 'DK00000140', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), 2),
 (1034, 'DK00000401', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -416, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -416, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom)), 2),
 (1034, 'DK00000145', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -416, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -416, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -416, @Hom)), 2),
 (1045, 'DK00000745', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -357, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -357, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -357, @Hom)), 2),
 (1046, 'DK00000347', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -386, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -386, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -386, @Hom)), 3),
 (1054, 'DK00000770', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -389, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -389, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -389, @Hom)), 2),
 (1058, 'DK00000616', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -169, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -169, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -169, @Hom)), 2),
 (1059, 'DK00000713', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -261, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -261, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -261, @Hom)), 2),
 (1060, 'DK00000674', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -263, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -263, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -263, @Hom)), 2),
 (1063, 'DK00000728', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -170, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -170, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -170, @Hom)), 2),
 (1066, 'DK00000680', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -370, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -370, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -370, @Hom)), 3),
 (1067, 'DK00000696', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -410, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -410, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -410, @Hom)), 3),
 (1073, 'DK00000222', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -365, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -365, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom)), 3),
 (1073, 'DK00000495', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -365, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -365, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -365, @Hom)), 3),
 (1075, 'DK00000715', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -333, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -333, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -333, @Hom)), 2),
 (1077, 'DK00000614', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -108, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -108, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -108, @Hom)), 2),
 (1081, 'DK00000591', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), 3),
 (1081, 'DK00000398', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -383, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -383, @Hom)), 3),
 (1082, 'DK00000709', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -196, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -196, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -196, @Hom)), 3),
 (1092, 'DK00000698', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -76, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -76, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -76, @Hom)), 2),
 (1094, 'DK00000759', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -85, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -85, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -85, @Hom)), 2),
 (1097, 'DK00000256', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom)), 3),
 (1098, 'DK00000550', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -355, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -355, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -355, @Hom)), 3),
 (1100, 'DK00000587', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -411, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -411, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -411, @Hom)), 3),
 (1107, 'DK00000182', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom)), 2),
 (1107, 'DK00000451', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -420, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -420, @Hom)), 3),
 (1109, 'DK00000664', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -110, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -110, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -110, @Hom)), 3),
 (1111, 'DK00000101', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -367, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -367, @Hom)), 3),
 (1115, 'DK00000345', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -399, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -399, @Hom)), 3),
 (1117, 'DK00000506', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -387, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -387, @Hom)), 3),
 (1124, 'DK00000726', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -305, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -305, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -305, @Hom)), 2),
 (1128, 'DK00000649', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -242, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -242, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -242, @Hom)), 2),
 (1132, 'DK00000671', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -368, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -368, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -368, @Hom)), 3),
 (1137, 'DK00000817', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -183, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -183, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom)), 2),
 (1137, 'DK00000730', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -183, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -183, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -183, @Hom)), 3),
 (1145, 'DK00000638', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -293, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -293, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -293, @Hom)), 3),
 (1146, 'DK00000739', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -270, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -270, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -270, @Hom)), 3),
 (1154, 'DK00000689', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -288, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -288, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -288, @Hom)), 3),
 (1156, 'DK00000668', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -190, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -190, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -190, @Hom)), 2),
 (1166, 'DK00000640', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -244, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -244, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -244, @Hom)), 3),
 (1167, 'DK00000209', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom)), 3),
 (1167, 'DK00000428', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -371, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -371, @Hom)), 3),
 (1184, 'DK00000682', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -53, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -53, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -53, @Hom)), 3),
 (1185, 'DK00000268', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -211, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -211, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -211, @Hom)), 2),
 (1186, 'DK00000135', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -254, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -254, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -254, @Hom)), 2),
 (1188, 'DK00000315', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -237, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -237, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -237, @Hom)), 3),
 (1189, 'DK00000623', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), 3),
 (1189, 'DK00000623', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), 3),
 (1190, 'DK00000610', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -52, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -52, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -52, @Hom)), 2),
 (1191, 'DK00000511', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -255, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -255, @Hom)), 3),
 (1193, 'DK00000701', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), 3),
 (1193, 'DK00000701', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), 2),
 (1194, 'DK00000242', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -308, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -308, @Hom)), 3),
 (1197, 'DK00000691', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -44, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -44, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -44, @Hom)), 3),
 (1198, 'DK00000672', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -73, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -73, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -73, @Hom)), 2),
 (1198, 'DK00000672', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -73, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -73, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -73, @Hom)), 2),
 (1199, 'DK00000624', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -46, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -46, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -46, @Hom)), 3),
 (1203, 'DK00000648', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -71, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -71, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -71, @Hom)), 3),
 (1203, 'DK00000648', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -71, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -71, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -71, @Hom)), 2),
 (1204, 'DK00000784', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -42, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -42, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -42, @Hom)), 2),
 (1206, 'DK00000699', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), 2),
 (1208, 'DK00000632', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -44, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -44, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -44, @Hom)), 2),
 (1209, 'DK00000786', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -37, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -37, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -37, @Hom)), 3),
 (1210, 'DK00000677', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), 2),
 (1211, 'DK00000748', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -52, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -52, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -52, @Hom)), 3),
 (1213, 'DK00000385', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -238, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -238, @Hom)), 2),
 (1214, 'DK00000688', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -79, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -79, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -79, @Hom)), 3),
 (1214, 'DK00000688', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -79, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -79, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -79, @Hom)), 3),
 (1215, 'DK00000762', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -70, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -70, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom)), 2),
 (1215, 'DK00000762', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -70, @Hom)), 2),
 (1216, 'DK00000163', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -250, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -250, @Hom)), 3),
 (1217, 'DK00000676', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -43, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -43, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -43, @Hom)), 3),
 (1219, 'DK00000729', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), 3),
 (1219, 'DK00000729', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -81, @Hom)), 2),
 (1220, 'DK00000732', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), 3),
 (1220, 'DK00000732', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), 3),
 (1222, 'DK00000693', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -68, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -68, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -68, @Hom)), 2),
 (1222, 'DK00000693', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -68, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -68, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -68, @Hom)), 3),
 (1224, 'DK00000735', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -81, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), 3),
 (1224, 'DK00000735', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -81, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -81, @Hom)), 2),
 (1226, 'DK00000724', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -40, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -40, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -40, @Hom)), 3),
 (1227, 'DK00000686', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -78, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -78, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -78, @Hom)), 2),
 (1227, 'DK00000686', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -78, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -78, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -78, @Hom)), 3),
 (1228, 'DK00000658', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -70, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -70, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom)), 2),
 (1228, 'DK00000658', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -70, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -70, @Hom)), 3),
 (1230, 'DK00000781', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), 2),
 (1232, 'DK00000119', DATEADD(DAY, -2, DATEADD(MONTH, 6, DATEADD(DAY, -294, @Hom))), DATEADD(MONTH, 6, DATEADD(DAY, -294, @Hom)), DATEADD(MONTH, 12, DATEADD(DAY, -294, @Hom)), 3),
 (1234, 'DK00000775', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), 2),
 (1234, 'DK00000775', DATEADD(DAY, -2, DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom))), DATEADD(MONTH, 2, DATEADD(DAY, -82, @Hom)), DATEADD(MONTH, 3, DATEADD(DAY, -82, @Hom)), 2),
 (1235, 'DK00000734', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -36, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -36, @Hom)), 2),
 (1236, 'DK00000785', DATEADD(DAY, -2, DATEADD(MONTH, 1, DATEADD(DAY, -53, @Hom))), DATEADD(MONTH, 1, DATEADD(DAY, -53, @Hom)), DATEADD(MONTH, 2, DATEADD(DAY, -53, @Hom)), 3);

/* ---------- Sách đền đã nhận (bản sách mới) ---------- */
INSERT BanSach (MaDKCB, MaDauSach, TrangThai, GhiChu) VALUES
 ('DK00000859', 145, 'TREN_GIA', N'Sách đền'),
 ('DK00000860', 104, 'TREN_GIA', N'Sách đền'),
 ('DK00000861', 146, 'TREN_GIA', N'Sách đền'),
 ('DK00000862', 189, 'TREN_GIA', N'Sách đền');

/* ---------- Biên bản đền bù ---------- */
INSERT BienBanDenBu (MaPhieuMuon, MaDKCB, NgayLap, LoaiSuCo, SoTrangHong, HinhThucDen, SoTienDen, MaDKCBThayThe, DaNopDen, NoiDungKyLuat, MaNV) VALUES
 (1256, 'DK00000114', DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -182, @Hom))), 'HONG_TRANG', 20, 'THEO_TRANG', 10000, NULL, 0, NULL, 2),
 (1257, 'DK00000519', DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -181, @Hom))), 'HONG_TRANG', 40, 'THEO_TRANG', 20000, NULL, 1, NULL, 3),
 (1258, 'DK00000269', DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -199, @Hom))), 'HONG_TRANG', 3, 'THEO_TRANG', 1500, NULL, 1, NULL, 3),
 (1259, 'DK00000393', DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom))), 'HONG_TRANG', 21, 'THEO_TRANG', 10500, NULL, 1, NULL, 2),
 (1260, 'DK00000394', DATEADD(DAY, -5, DATEADD(MONTH, 6, DATEADD(DAY, -185, @Hom))), 'HONG_TRANG', 18, 'THEO_TRANG', 9000, NULL, 0, NULL, 3),
 (1261, 'DK00000517', DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 'HONG_BIA', NULL, 'SACH_THAY_THE', 0, 'DK00000859', 1, NULL, 3),
 (1262, 'DK00000130', DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -192, @Hom))), 'HONG_BIA', NULL, 'SACH_THAY_THE', 0, 'DK00000860', 1, NULL, 3),
 (1263, 'DK00000529', DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -184, @Hom))), 'HONG_BIA', NULL, 'SACH_THAY_THE', 0, 'DK00000861', 1, NULL, 2),
 (1264, 'DK00000389', DATEADD(DAY, -6, DATEADD(MONTH, 6, DATEADD(DAY, -186, @Hom))), 'HONG_BIA', NULL, 'SACH_THAY_THE', 0, NULL, 0, NULL, 2),
 (1265, 'DK00000660', DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -98, @Hom))), 'MAT', NULL, 'GIA_BIA_X5', 1240000, NULL, 1, NULL, 2),
 (1266, 'DK00000611', DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -58, @Hom))), 'MAT', NULL, 'GIA_BIA_X5', 920000, NULL, 1, NULL, 3),
 (1267, 'DK00000751', DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -87, @Hom))), 'MAT', NULL, 'THEO_TRANG', 150000, NULL, 1, NULL, 2),
 (1268, 'DK00000675', DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -94, @Hom))), 'MAT', NULL, 'GIA_BIA_X5', 650000, NULL, 0, NULL, 3),
 (1269, 'DK00000679', DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -162, @Hom))), 'MAT', NULL, 'GIA_BIA_X5', 765000, NULL, 0, NULL, 2),
 (1270, 'DK00000804', DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -171, @Hom))), 'MAT', NULL, 'THEO_TRANG', 62000, NULL, 0, NULL, 3),
 (1271, 'DK00000813', DATEADD(DAY, 25, DATEADD(MONTH, 1, DATEADD(DAY, -175, @Hom))), 'MAT', NULL, 'THEO_TRANG', 58000, NULL, 1, NULL, 2),
 (1272, 'DK00000777', DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -170, @Hom))), 'MAT', NULL, 'SACH_THAY_THE', 0, NULL, 0, NULL, 3),
 (1273, 'DK00000670', DATEADD(DAY, -10, DATEADD(MONTH, 1, DATEADD(DAY, -167, @Hom))), 'MAT', NULL, 'SACH_THAY_THE', 0, NULL, 0, NULL, 2),
 (1274, 'DK00000716', DATEADD(DAY, 8, DATEADD(MONTH, 1, DATEADD(DAY, -174, @Hom))), 'MAT', NULL, 'SACH_THAY_THE', 0, 'DK00000862', 1, NULL, 2),
 (1275, 'DK00000836', DATEADD(DAY, 8, DATEADD(MONTH, 6, DATEADD(DAY, -200, @Hom))), 'MAT', NULL, 'THEO_TRANG', 94000, NULL, 1, N'Kiểm điểm trước đơn vị, khiển trách theo quy định quản lý tài liệu mật.', 3),
 (1276, 'DK00000841', DATEADD(DAY, 8, DATEADD(MONTH, 6, DATEADD(DAY, -201, @Hom))), 'MAT', NULL, 'THEO_TRANG', 106000, NULL, 0, N'Kiểm điểm trước đơn vị, khiển trách theo quy định quản lý tài liệu mật.', 3);

/* ---------- Tính tiền phạt quá hạn theo R8 (lũy tiến, sách mật tính như giáo trình) ---------- */
UPDATE c
SET TienPhatQuaHan = CASE WHEN t.Tre <= 0 THEN 0
        ELSE (CASE WHEN t.Tre < cs.NguongNgay THEN t.Tre ELSE cs.NguongNgay END) * cs.MucPhat1
           + (CASE WHEN t.Tre > cs.NguongNgay THEN t.Tre - cs.NguongNgay ELSE 0 END) * cs.MucPhat2 END
FROM ChiTietMuon c
JOIN BanSach b     ON b.MaDKCB = c.MaDKCB
JOIN DauSach d     ON d.MaDauSach = b.MaDauSach
JOIN LoaiTaiLieu l ON l.MaLoai = d.MaLoai
JOIN ChinhSachMuon cs ON cs.MaChinhSach = CASE WHEN d.DoMat > 0 THEN 'GT' ELSE l.MaChinhSach END
CROSS APPLY (SELECT DATEDIFF(DAY, c.HanTra, c.NgayTra) AS Tre) t
WHERE c.MaPhieuMuon >= 1001 AND c.NgayTra IS NOT NULL;

UPDATE ChiTietMuon SET DaNopPhat = 1
WHERE MaPhieuMuon >= 1001 AND TienPhatQuaHan = 0;

/* ---------- Đặt lại sequence để mã ĐKCB sinh sau không trùng ---------- */
DECLARE @Max INT = (SELECT MAX(CAST(SUBSTRING(MaDKCB, 3, 8) AS INT)) FROM BanSach);
DECLARE @Sql NVARCHAR(200) = N'ALTER SEQUENCE seq_MaDKCB RESTART WITH ' + CAST(@Max + 1 AS NVARCHAR(10));
EXEC (@Sql);

COMMIT;
GO

/* ---------- Kiểm tra nhanh ---------- */
SELECT N'Đầu sách' AS Muc, COUNT(*) AS SoLuong FROM DauSach
UNION ALL SELECT N'Bản sách', COUNT(*) FROM BanSach
UNION ALL SELECT N'  - trên giá', COUNT(*) FROM BanSach WHERE TrangThai = 'TREN_GIA'
UNION ALL SELECT N'  - đang mượn', COUNT(*) FROM BanSach WHERE TrangThai = 'DANG_MUON'
UNION ALL SELECT N'  - hỏng', COUNT(*) FROM BanSach WHERE TrangThai = 'HONG'
UNION ALL SELECT N'  - mất', COUNT(*) FROM BanSach WHERE TrangThai = 'MAT'
UNION ALL SELECT N'Bạn đọc', COUNT(*) FROM BanDoc
UNION ALL SELECT N'Phiếu mượn', COUNT(*) FROM PhieuMuon
UNION ALL SELECT N'Lượt mượn', COUNT(*) FROM ChiTietMuon
UNION ALL SELECT N'Lượt đang mở', COUNT(*) FROM v_SachDangMuon
UNION ALL SELECT N'Lượt quá hạn', COUNT(*) FROM v_QuaHan
UNION ALL SELECT N'Lần gia hạn', COUNT(*) FROM GiaHan
UNION ALL SELECT N'Biên bản đền bù', COUNT(*) FROM BienBanDenBu
UNION ALL SELECT N'Bạn đọc còn nợ', COUNT(*) FROM v_BanDocConNo;

/* Kiểm tra nhất quán: phải trả về 0 dòng */
SELECT b.MaDKCB, b.TrangThai FROM BanSach b
WHERE (b.TrangThai = 'DANG_MUON' AND NOT EXISTS (SELECT 1 FROM ChiTietMuon c WHERE c.MaDKCB = b.MaDKCB AND c.NgayTra IS NULL))
   OR (b.TrangThai <> 'DANG_MUON' AND EXISTS (SELECT 1 FROM ChiTietMuon c WHERE c.MaDKCB = b.MaDKCB AND c.NgayTra IS NULL));
GO
SET NOEXEC OFF;
GO
