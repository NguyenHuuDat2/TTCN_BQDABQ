
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET collation_connection = utf8mb4_unicode_ci;


-- 1. Cấu trúc CSDL
CREATE TABLE vai_tro (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ma_vai_tro VARCHAR(50) NOT NULL UNIQUE,
    ten_vai_tro VARCHAR(255) NOT NULL,
    mo_ta TEXT,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chi_nhanh (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ma_chi_nhanh VARCHAR(50) NOT NULL UNIQUE,
    ten_chi_nhanh VARCHAR(255) NOT NULL,
    dia_chi VARCHAR(500) NOT NULL,
    so_dien_thoai VARCHAR(20),
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tai_khoan (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_vai_tro BIGINT UNSIGNED NOT NULL,
    id_chi_nhanh BIGINT UNSIGNED,
    ho_ten VARCHAR(255) NOT NULL,
    ten_dang_nhap VARCHAR(100) NOT NULL UNIQUE,
    mat_khau VARCHAR(255) NOT NULL,
    ma_qr_nhan_vien VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL UNIQUE,
    so_dien_thoai VARCHAR(20),
    trang_thai VARCHAR(20) NOT NULL,
    FOREIGN KEY (id_vai_tro) REFERENCES vai_tro(id),
    FOREIGN KEY (id_chi_nhanh) REFERENCES chi_nhanh(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE danh_muc_san_pham (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ma_danh_muc VARCHAR(50) NOT NULL UNIQUE,
    ten_danh_muc VARCHAR(255) NOT NULL,
    mo_ta TEXT,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE san_pham (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_danh_muc BIGINT UNSIGNED NOT NULL,
    ma_san_pham VARCHAR(50) NOT NULL UNIQUE,
    ma_vach VARCHAR(100) UNIQUE,
    ten_san_pham VARCHAR(255) NOT NULL,
    don_vi_tinh VARCHAR(50) NOT NULL,
    gia_ban DECIMAL(18,2) NOT NULL,
    trang_thai VARCHAR(20) NOT NULL,
    FOREIGN KEY (id_danh_muc) REFERENCES danh_muc_san_pham(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ton_kho (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_chi_nhanh BIGINT UNSIGNED NOT NULL,
    id_san_pham BIGINT UNSIGNED NOT NULL,
    so_luong_hien_co INT NOT NULL,
    so_luong_da_giu INT NOT NULL DEFAULT 0,
    nguong_canh_bao INT,
    thoi_gian_cap_nhat DATETIME NOT NULL,

    CONSTRAINT ck_ton_kho_so_luong CHECK (so_luong_hien_co >= 0 AND so_luong_da_giu >= 0 AND so_luong_da_giu <= so_luong_hien_co),
    CONSTRAINT uq_ton_kho_chi_nhanh_san_pham
        UNIQUE (id_chi_nhanh, id_san_pham),

    FOREIGN KEY (id_chi_nhanh) REFERENCES chi_nhanh(id),
    FOREIGN KEY (id_san_pham) REFERENCES san_pham(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE bien_dong_kho (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_ton_kho BIGINT UNSIGNED NOT NULL,
    loai_bien_dong VARCHAR(30) NOT NULL,
    so_luong_thay_doi INT NOT NULL,
    ma_chung_tu VARCHAR(100),
    ly_do VARCHAR(255),
    id_nguoi_thuc_hien BIGINT UNSIGNED,
    thoi_gian_tao DATETIME NOT NULL,
    FOREIGN KEY (id_ton_kho) REFERENCES ton_kho(id),
    FOREIGN KEY (id_nguoi_thuc_hien) REFERENCES tai_khoan(id),
    INDEX idx_bdk_thoi_gian (thoi_gian_tao, id),
    INDEX idx_bdk_chung_tu (ma_chung_tu)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ca_lam_viec (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_chi_nhanh BIGINT UNSIGNED NOT NULL,
    ngay_lam_viec DATE NOT NULL,
    loai_ca VARCHAR(20) NOT NULL,
    ten_ca VARCHAR(100) NULL,
    gio_bat_dau DATETIME NOT NULL,
    gio_ket_thuc DATETIME NOT NULL,
    trang_thai VARCHAR(20) NOT NULL,
    FOREIGN KEY (id_chi_nhanh) REFERENCES chi_nhanh(id),
    INDEX idx_ca_cn_ngay (id_chi_nhanh, ngay_lam_viec)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE phan_cong_ca (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_ca_lam_viec BIGINT UNSIGNED NOT NULL,
    id_tai_khoan BIGINT UNSIGNED NOT NULL,
    nhiem_vu VARCHAR(50) NOT NULL,
    la_thu_ngan_chinh TINYINT(1) NOT NULL DEFAULT 0,
    id_ca_co_thu_ngan_chinh BIGINT UNSIGNED GENERATED ALWAYS AS
        (CASE WHEN la_thu_ngan_chinh = 1 THEN id_ca_lam_viec ELSE NULL END) PERSISTENT,
    UNIQUE KEY uq_pc_ca_nv (id_ca_lam_viec,id_tai_khoan),
    UNIQUE KEY uq_pc_mot_chinh (id_ca_co_thu_ngan_chinh),
    UNIQUE KEY uq_pc_id_ca (id,id_ca_lam_viec),
    CHECK (la_thu_ngan_chinh IN (0,1)),
    ghi_chu VARCHAR(255),
    FOREIGN KEY (id_ca_lam_viec) REFERENCES ca_lam_viec(id),
    FOREIGN KEY (id_tai_khoan) REFERENCES tai_khoan(id),
    INDEX idx_pc_ca_nv (id_ca_lam_viec, id_tai_khoan, nhiem_vu)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE phien_thu_ngan (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_phan_cong_ca BIGINT UNSIGNED NOT NULL,
    id_ca_lam_viec BIGINT UNSIGNED NOT NULL UNIQUE,
    thoi_gian_mo DATETIME NOT NULL,
    thoi_gian_dong DATETIME,
    tien_dau_ca DECIMAL(18,2) NOT NULL,
    tien_du_kien_cuoi_ca DECIMAL(18,2),
    tien_thuc_te DECIMAL(18,2),
    tien_chenh_lech DECIMAL(18,2),
    trang_thai VARCHAR(30) NOT NULL,
    id_nguoi_doi_soat BIGINT UNSIGNED,
    thoi_gian_doi_soat DATETIME,
    FOREIGN KEY (id_phan_cong_ca,id_ca_lam_viec) REFERENCES phan_cong_ca(id,id_ca_lam_viec),
    FOREIGN KEY (id_ca_lam_viec) REFERENCES ca_lam_viec(id),
    UNIQUE KEY uq_phien_id_ca (id,id_ca_lam_viec),
    FOREIGN KEY (id_nguoi_doi_soat) REFERENCES tai_khoan(id),
    INDEX idx_phien_pc_trang_thai (id_phan_cong_ca, trang_thai)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE cham_cong_ca (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_phan_cong_ca BIGINT UNSIGNED NOT NULL UNIQUE,
    id_ca_lam_viec BIGINT UNSIGNED NOT NULL,
    id_phien_thu_ngan BIGINT UNSIGNED NOT NULL,
    thoi_gian_vao DATETIME NOT NULL,
    thoi_gian_ra DATETIME NULL,
    FOREIGN KEY (id_phan_cong_ca,id_ca_lam_viec) REFERENCES phan_cong_ca(id,id_ca_lam_viec),
    FOREIGN KEY (id_phien_thu_ngan,id_ca_lam_viec) REFERENCES phien_thu_ngan(id,id_ca_lam_viec),
    INDEX idx_cc_phien_ra (id_phien_thu_ngan,thoi_gian_ra),
    CHECK (thoi_gian_ra IS NULL OR thoi_gian_ra >= thoi_gian_vao)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE khach_hang (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ho_ten VARCHAR(255) NOT NULL,
    so_dien_thoai VARCHAR(20) NOT NULL UNIQUE,
    diem_hien_co INT NOT NULL,
    ngay_dang_ky DATETIME NOT NULL,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chinh_sach_tich_diem (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    so_tien_quy_doi DECIMAL(18,2) NOT NULL,
    so_diem_nhan INT NOT NULL,
    thoi_gian_bat_dau DATETIME NOT NULL,
    thoi_gian_ket_thuc DATETIME,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chuong_trinh_khuyen_mai (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ten_chuong_trinh VARCHAR(255) NOT NULL,
    loai_giam_gia VARCHAR(30) NOT NULL,
    gia_tri_giam DECIMAL(18,2) NOT NULL,
    hoa_don_toi_thieu DECIMAL(18,2),
    giam_toi_da DECIMAL(18,2),
    thoi_gian_bat_dau DATETIME NOT NULL,
    thoi_gian_ket_thuc DATETIME NOT NULL,
    trang_thai VARCHAR(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE hoa_don (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    so_hoa_don VARCHAR(50) NOT NULL UNIQUE,
    id_phien_thu_ngan BIGINT UNSIGNED NOT NULL,
    id_thu_ngan BIGINT UNSIGNED NOT NULL,
    id_khach_hang BIGINT UNSIGNED,
    id_chuong_trinh_khuyen_mai BIGINT UNSIGNED,
    tong_tien_hang DECIMAL(18,2) NOT NULL,
    tong_giam_gia DECIMAL(18,2) NOT NULL,
    tien_phai_thanh_toan DECIMAL(18,2) NOT NULL,
    trang_thai VARCHAR(20) NOT NULL,
    ma_yeu_cau VARCHAR(100) NOT NULL UNIQUE,
    thoi_gian_tao DATETIME NOT NULL,
    thoi_gian_hoan_tat DATETIME,
    FOREIGN KEY (id_phien_thu_ngan) REFERENCES phien_thu_ngan(id),
    FOREIGN KEY (id_thu_ngan) REFERENCES tai_khoan(id),
    INDEX idx_hd_thu_ngan (id_thu_ngan,thoi_gian_tao),
    FOREIGN KEY (id_khach_hang) REFERENCES khach_hang(id),
    FOREIGN KEY (id_chuong_trinh_khuyen_mai) REFERENCES chuong_trinh_khuyen_mai(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE lich_su_tich_diem (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_khach_hang BIGINT UNSIGNED NOT NULL,
    id_hoa_don BIGINT UNSIGNED NOT NULL UNIQUE,
    id_chinh_sach_tich_diem BIGINT UNSIGNED,
    so_diem_cong INT NOT NULL,
    thoi_gian_tao DATETIME NOT NULL,
    ghi_chu VARCHAR(255),
    FOREIGN KEY (id_khach_hang) REFERENCES khach_hang(id),
    FOREIGN KEY (id_hoa_don) REFERENCES hoa_don(id),
    FOREIGN KEY (id_chinh_sach_tich_diem) REFERENCES chinh_sach_tich_diem(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ap_dung_khuyen_mai_chi_nhanh (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_chuong_trinh_khuyen_mai BIGINT UNSIGNED NOT NULL,
    id_chi_nhanh BIGINT UNSIGNED NOT NULL,
    FOREIGN KEY (id_chuong_trinh_khuyen_mai) REFERENCES chuong_trinh_khuyen_mai(id),
    FOREIGN KEY (id_chi_nhanh) REFERENCES chi_nhanh(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chi_tiet_hoa_don (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_hoa_don BIGINT UNSIGNED NOT NULL,
    id_san_pham BIGINT UNSIGNED NOT NULL,
    so_luong INT NOT NULL,
    don_gia DECIMAL(18,2) NOT NULL,
    thanh_tien DECIMAL(18,2) NOT NULL,
    FOREIGN KEY (id_hoa_don) REFERENCES hoa_don(id),
    FOREIGN KEY (id_san_pham) REFERENCES san_pham(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE thanh_toan (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_hoa_don BIGINT UNSIGNED NOT NULL UNIQUE,
    phuong_thuc VARCHAR(30) NOT NULL,
    so_tien_thanh_toan DECIMAL(18,2) NOT NULL,
    so_tien_khach_dua DECIMAL(18,2),
    so_tien_tra_lai DECIMAL(18,2),
    noi_dung_chuyen_khoan VARCHAR(255),
    trang_thai VARCHAR(20) NOT NULL,
    id_nguoi_xac_nhan BIGINT UNSIGNED,
    thoi_gian_xac_nhan DATETIME,
    FOREIGN KEY (id_hoa_don) REFERENCES hoa_don(id),
    FOREIGN KEY (id_nguoi_xac_nhan) REFERENCES tai_khoan(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE phieu_dieu_chuyen (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ma_phieu VARCHAR(50) NOT NULL UNIQUE,
    ma_yeu_cau VARCHAR(64) NOT NULL,
    loai_phieu VARCHAR(30) NOT NULL,
    ngay_mong_muon_nhan DATE,
    muc_do_uu_tien VARCHAR(20) NOT NULL DEFAULT 'BINH_THUONG',
    -- De xuat luc tao, duoc doi tac xac nhan luc duyet (chua can ban ghi van_chuyen).
    ben_chiu_phi_de_xuat VARCHAR(20) NOT NULL,
    id_nguoi_xac_nhan_chiu_phi BIGINT UNSIGNED,
    thoi_gian_xac_nhan_chiu_phi DATETIME,
    id_admin_xac_nhan_chi_phi BIGINT UNSIGNED,
    thoi_gian_admin_xac_nhan_chi_phi DATETIME,
    id_chi_nhanh_xuat BIGINT UNSIGNED NOT NULL,
    id_chi_nhanh_nhan BIGINT UNSIGNED NOT NULL,
    id_nguoi_tao BIGINT UNSIGNED NOT NULL,
    id_nguoi_duyet BIGINT UNSIGNED,
    id_nguoi_xuat BIGINT UNSIGNED,
    id_nguoi_nhan BIGINT UNSIGNED,
    id_nguoi_huy BIGINT UNSIGNED,
    thoi_gian_huy DATETIME,
    ly_do_tu_choi_huy VARCHAR(500),
    trang_thai VARCHAR(30) NOT NULL,
    thoi_gian_tao DATETIME NOT NULL,
    thoi_gian_duyet DATETIME,
    thoi_gian_xuat DATETIME,
    thoi_gian_nhan DATETIME,
    thoi_gian_hoan_tat DATETIME,
    ghi_chu VARCHAR(255),
    FOREIGN KEY (id_chi_nhanh_xuat) REFERENCES chi_nhanh(id),
    FOREIGN KEY (id_chi_nhanh_nhan) REFERENCES chi_nhanh(id),
    FOREIGN KEY (id_nguoi_tao) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_duyet) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_xuat) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_nhan) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_huy) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_xac_nhan_chiu_phi) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_admin_xac_nhan_chi_phi) REFERENCES tai_khoan(id),
    CONSTRAINT uq_dc_nguoi_ma_yeu_cau UNIQUE (id_nguoi_tao, ma_yeu_cau),
    CONSTRAINT ck_dc_khac_chi_nhanh CHECK (id_chi_nhanh_xuat <> id_chi_nhanh_nhan),
    CONSTRAINT ck_dc_loai CHECK (loai_phieu IN ('YEU_CAU_NHAN', 'CHUYEN_DI')),
    CONSTRAINT ck_dc_trang_thai CHECK (trang_thai IN ('BAN_NHAP','CHO_DUYET','DA_DUYET','DANG_VAN_CHUYEN','CHO_XU_LY','DA_NHAN','DA_TU_CHOI','DA_HUY')),
    CONSTRAINT ck_dc_ben_chiu_phi CHECK (ben_chiu_phi_de_xuat IN ('BEN_XUAT','BEN_NHAN','CHUOI')),
    CONSTRAINT ck_dc_uu_tien CHECK (muc_do_uu_tien IN ('BINH_THUONG','KHAN_CAP')),
    INDEX idx_dc_xuat_thai_ngay (id_chi_nhanh_xuat, trang_thai, thoi_gian_tao),
    INDEX idx_dc_nhan_thai_ngay (id_chi_nhanh_nhan, trang_thai, thoi_gian_tao),
    INDEX idx_dc_ngay (thoi_gian_tao, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chi_tiet_dieu_chuyen (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_phieu_dieu_chuyen BIGINT UNSIGNED NOT NULL,
    id_san_pham BIGINT UNSIGNED NOT NULL,
    so_luong_yeu_cau INT NOT NULL,
    so_luong_duyet INT,
    ly_do_dieu_chinh_duyet VARCHAR(255),
    so_luong_xuat INT,
    so_luong_nhan INT COMMENT 'Hang tot thuc nhan',
    so_luong_hong INT,
    ghi_chu_kiem_nhan VARCHAR(500),
    FOREIGN KEY (id_phieu_dieu_chuyen) REFERENCES phieu_dieu_chuyen(id),
    FOREIGN KEY (id_san_pham) REFERENCES san_pham(id),
    CONSTRAINT uq_ctdc_phieu_sp UNIQUE (id_phieu_dieu_chuyen, id_san_pham),
    CONSTRAINT ck_ctdc_yc CHECK (so_luong_yeu_cau > 0),
    CONSTRAINT ck_ctdc_duyet CHECK (so_luong_duyet IS NULL OR (so_luong_duyet >= 0 AND so_luong_duyet <= so_luong_yeu_cau)),
    CONSTRAINT ck_ctdc_xuat CHECK (so_luong_xuat IS NULL OR (so_luong_duyet IS NOT NULL AND so_luong_xuat = so_luong_duyet)),
    CONSTRAINT ck_ctdc_nhan CHECK ((so_luong_nhan IS NULL AND so_luong_hong IS NULL) OR (so_luong_nhan IS NOT NULL AND so_luong_hong IS NOT NULL AND so_luong_xuat IS NOT NULL AND so_luong_nhan >= 0 AND so_luong_hong >= 0 AND so_luong_nhan + so_luong_hong <= so_luong_xuat))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE van_chuyen (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_phieu_dieu_chuyen BIGINT UNSIGNED NOT NULL UNIQUE,
    phuong_thuc_van_chuyen VARCHAR(30) NOT NULL,
    id_nhan_vien_van_chuyen BIGINT UNSIGNED,
    ten_don_vi_van_chuyen VARCHAR(255),
    ten_nguoi_van_chuyen VARCHAR(255),
    phuong_tien VARCHAR(100),
    ben_chiu_phi VARCHAR(20) NOT NULL,
    ma_van_don VARCHAR(100),
    thoi_gian_bat_dau DATETIME,
    thoi_gian_giao DATETIME,
    id_chi_nhanh_chiu_phi BIGINT UNSIGNED,
    trang_thai_thanh_toan_phi VARCHAR(20),
    FOREIGN KEY (id_phieu_dieu_chuyen) REFERENCES phieu_dieu_chuyen(id),
    FOREIGN KEY (id_nhan_vien_van_chuyen) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_chi_nhanh_chiu_phi) REFERENCES chi_nhanh(id),
    CONSTRAINT ck_vc_phuong_thuc CHECK (phuong_thuc_van_chuyen IN ('NOI_BO','THUE_NGOAI')),
    CONSTRAINT ck_vc_ben_phi CHECK ((ben_chiu_phi = 'CHUOI' AND id_chi_nhanh_chiu_phi IS NULL) OR (ben_chiu_phi IN ('BEN_XUAT','BEN_NHAN') AND id_chi_nhanh_chiu_phi IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chi_phi_van_chuyen (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_van_chuyen BIGINT UNSIGNED NOT NULL,
    loai_chi_phi VARCHAR(50) NOT NULL,
    so_tien_du_kien DECIMAL(18,2),
    so_tien_thuc_te DECIMAL(18,2),
    ghi_chu VARCHAR(255),
    id_nguoi_ghi_nhan BIGINT UNSIGNED,
    thoi_gian_tao DATETIME NOT NULL,
    FOREIGN KEY (id_van_chuyen) REFERENCES van_chuyen(id),
    FOREIGN KEY (id_nguoi_ghi_nhan) REFERENCES tai_khoan(id),
    CONSTRAINT ck_cpvc_so_tien CHECK ((so_tien_du_kien IS NULL OR so_tien_du_kien >= 0) AND (so_tien_thuc_te IS NULL OR so_tien_thuc_te >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE xu_ly_chenh_lech (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_chi_tiet_dieu_chuyen BIGINT UNSIGNED NOT NULL,
    loai_chenh_lech VARCHAR(20) NOT NULL,
    so_luong_xu_ly INT NOT NULL,
    phuong_an_xu_ly VARCHAR(30) NOT NULL,
    id_chi_nhanh_kiem_chung BIGINT UNSIGNED,
    id_nguoi_xac_minh BIGINT UNSIGNED NOT NULL,
    thoi_gian_xac_minh DATETIME NOT NULL,
    id_nguoi_xu_ly BIGINT UNSIGNED NOT NULL,
    ly_do VARCHAR(500) NOT NULL,
    bang_chung VARCHAR(500),
    ma_yeu_cau VARCHAR(64) NOT NULL UNIQUE,
    thoi_gian_xu_ly DATETIME NOT NULL,
    FOREIGN KEY (id_chi_tiet_dieu_chuyen) REFERENCES chi_tiet_dieu_chuyen(id),
    FOREIGN KEY (id_chi_nhanh_kiem_chung) REFERENCES chi_nhanh(id),
    FOREIGN KEY (id_nguoi_xac_minh) REFERENCES tai_khoan(id),
    FOREIGN KEY (id_nguoi_xu_ly) REFERENCES tai_khoan(id),
    CONSTRAINT ck_xlcl_sl CHECK (so_luong_xu_ly > 0),
    CONSTRAINT ck_xlcl_loai CHECK (loai_chenh_lech IN ('THIEU','HONG')),
    CONSTRAINT ck_xlcl_pa CHECK (phuong_an_xu_ly IN ('TIM_LAI_KHO_XUAT','TON_THAT','HUY_HANG','HOAN_HANG'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE thong_bao (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_tai_khoan_nhan BIGINT UNSIGNED NOT NULL,
    tieu_de VARCHAR(255) NOT NULL,
    noi_dung TEXT NOT NULL,
    loai_thong_bao VARCHAR(50) NOT NULL,
    doi_tuong_lien_quan VARCHAR(50),
    id_doi_tuong_lien_quan BIGINT UNSIGNED,
    thoi_gian_tao DATETIME NOT NULL,
    thoi_gian_da_doc DATETIME,
    FOREIGN KEY (id_tai_khoan_nhan) REFERENCES tai_khoan(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE lich_su_thao_tac (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_tai_khoan BIGINT UNSIGNED NOT NULL,
    loai_thao_tac VARCHAR(50) NOT NULL,
    doi_tuong_tac_dong VARCHAR(50) NOT NULL,
    id_doi_tuong BIGINT UNSIGNED,
    noi_dung_thay_doi TEXT,
    -- Dung cho cac hanh dong dieu chuyen co idempotency; cu van de NULL.
    ma_yeu_cau VARCHAR(64),
    ma_bam_yeu_cau CHAR(64),
    thoi_gian_tao DATETIME NOT NULL,
    FOREIGN KEY (id_tai_khoan) REFERENCES tai_khoan(id),
    CONSTRAINT uq_ls_thao_tac_yeu_cau UNIQUE (doi_tuong_tac_dong, id_doi_tuong, loai_thao_tac, ma_yeu_cau)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- 2. Dữ liệu mẫu
 -- 01. Vai trò và chi nhánh

INSERT INTO vai_tro (ma_vai_tro, ten_vai_tro, trang_thai)
VALUES
    ('ADMIN',   'Admin chuỗi',      'DANG_DUNG'),
    ('MANAGER', 'Cửa hàng trưởng',  'DANG_DUNG'),
    ('CASHIER', 'Thu ngân',         'DANG_DUNG');

SET @role_admin = (SELECT id FROM vai_tro WHERE ma_vai_tro = 'ADMIN');
SET @role_ql    = (SELECT id FROM vai_tro WHERE ma_vai_tro = 'MANAGER');
SET @role_tn    = (SELECT id FROM vai_tro WHERE ma_vai_tro = 'CASHIER');

INSERT INTO chi_nhanh
    (ma_chi_nhanh, ten_chi_nhanh, dia_chi, so_dien_thoai, trang_thai)
VALUES
    ('DEMO-a', 'Chi nhánh A', '12 Nguyễn Trãi', '02800000001', 'HOAT_DONG'),
    ('DEMO-b', 'Chi nhánh B', '35 Lê Lợi',     '02800000002', 'HOAT_DONG');

SET @cn_a = (SELECT id FROM chi_nhanh WHERE ma_chi_nhanh = 'DEMO-a');
SET @cn_b = (SELECT id FROM chi_nhanh WHERE ma_chi_nhanh = 'DEMO-b');


-- 02. Tài khoản demo. Mật khẩu các tài khoản hoạt động: PosDemo1411!

SET @mat_khau_demo = '$2b$10$K1oRkxUpjwHshENbAap57u7L5FEcCVDghvsXI9uy/wkj1GIwjFzwq';

INSERT INTO tai_khoan
    (id_vai_tro, id_chi_nhanh, ho_ten, ten_dang_nhap, mat_khau, trang_thai)
VALUES
    (@role_admin, NULL,  'Quản trị mẫu',     'demo_admin', @mat_khau_demo, 'HOAT_DONG'),
    (@role_ql,    @cn_a, 'Quản lý A',        'demo_ql_a',  @mat_khau_demo, 'HOAT_DONG'),
    (@role_ql,    @cn_b, 'Quản lý B',        'demo_ql_b',  @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_a, 'Thu ngân A',       'demo_tn',    @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_a, 'Thu ngân A1',       'demo_tn1',    @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_a, 'Thu ngân A2',       'demo_tn2',    @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_b, 'Thu ngân B',       'demo_tn_b',  @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_b, 'Thu ngân B1',       'demo_tn_b1',  @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_b, 'Thu ngân B2',       'demo_tn_b2',  @mat_khau_demo, 'HOAT_DONG'),
    (@role_tn,    @cn_a, 'Thu ngân đã khóa', 'demo_khoa',  @mat_khau_demo, 'BI_KHOA');

SET @admin = (SELECT id FROM tai_khoan WHERE ten_dang_nhap = 'demo_admin');
SET @ql_a  = (SELECT id FROM tai_khoan WHERE ten_dang_nhap = 'demo_ql_a');
SET @ql_b  = (SELECT id FROM tai_khoan WHERE ten_dang_nhap = 'demo_ql_b');
SET @tn_a  = (SELECT id FROM tai_khoan WHERE ten_dang_nhap = 'demo_tn');
SET @tn_b  = (SELECT id FROM tai_khoan WHERE ten_dang_nhap = 'demo_tn_b');


-- 03. Danh mục và sản phẩm

INSERT INTO danh_muc_san_pham
    (ma_danh_muc, ten_danh_muc, mo_ta, trang_thai)
VALUES
    ('DM001', 'Đồ uống',    'Nước uống đóng chai và đóng lon', 'DANG_DUNG'),
    ('DM002', 'Bánh kẹo',   'Bánh và đồ ăn nhẹ',              'DANG_DUNG'),
    ('DM003', 'Mì ăn liền', 'Mì gói và mì ly',                 'DANG_DUNG');

SET @dm_nuoc = (SELECT id FROM danh_muc_san_pham WHERE ma_danh_muc = 'DM001');
SET @dm_banh = (SELECT id FROM danh_muc_san_pham WHERE ma_danh_muc = 'DM002');
SET @dm_mi   = (SELECT id FROM danh_muc_san_pham WHERE ma_danh_muc = 'DM003');

INSERT INTO san_pham
    (id_danh_muc, ma_san_pham, ma_vach, ten_san_pham, don_vi_tinh, gia_ban, trang_thai)
VALUES
    (@dm_nuoc, 'DEMO-NUOC', '2990000000019', 'Nước suối 500 ml',    'Chai', 10000, 'DANG_DUNG'),
    (@dm_nuoc, 'DEMO-TRA',  '2990000000026', 'Trà đào 350 ml',      'Chai', 15000, 'DANG_DUNG'),
    (@dm_banh, 'DEMO-BANH', '2990000000033', 'Bánh quy bơ 80 g',    'Gói',  12000, 'DANG_DUNG'),
    (@dm_banh, 'DEMO-KEO',  NULL,            'Kẹo bạc hà 30 g',     'Gói',   5000, 'NGUNG_DUNG'),
    (@dm_mi,   'DEMO-MI',   '8934563138165', 'Mì tôm chua cay',     'Gói',   8000, 'DANG_DUNG'),
    (@dm_mi,   'DEMO-MILY', '2990000000064', 'Mì ly vị bò',         'Ly',   14000, 'DANG_DUNG');

SET @nuoc = (SELECT id FROM san_pham WHERE ma_san_pham = 'DEMO-NUOC');
SET @tra  = (SELECT id FROM san_pham WHERE ma_san_pham = 'DEMO-TRA');
SET @banh = (SELECT id FROM san_pham WHERE ma_san_pham = 'DEMO-BANH');
SET @mi   = (SELECT id FROM san_pham WHERE ma_san_pham = 'DEMO-MI');
SET @mily = (SELECT id FROM san_pham WHERE ma_san_pham = 'DEMO-MILY');


-- 04. Khách hàng và chính sách tích điểm

INSERT INTO khach_hang
    (ho_ten, so_dien_thoai, diem_hien_co, ngay_dang_ky, trang_thai)
VALUES
    ('Khách hàng mẫu', '0000000001', 27, '2026-11-14 06:30:00', 'HOAT_DONG'),
    ('Trần Minh Anh',  '0000000002', 36, '2026-11-14 07:15:00', 'HOAT_DONG'),
    ('Lê Hoàng Nam',   '0000000003',  0, '2026-11-14 09:00:00', 'HOAT_DONG');

SET @kh_1 = (SELECT id FROM khach_hang WHERE so_dien_thoai = '0000000001');
SET @kh_2 = (SELECT id FROM khach_hang WHERE so_dien_thoai = '0000000002');

INSERT INTO chinh_sach_tich_diem
    (so_tien_quy_doi, so_diem_nhan, thoi_gian_bat_dau, trang_thai)
VALUES
    (1000, 1, '2026-11-14 00:00:00', 'HIEU_LUC');

SET @cs_diem = LAST_INSERT_ID();


-- 05. Khuyến mãi theo chi nhánh

INSERT INTO chuong_trinh_khuyen_mai
    (ten_chuong_trinh, loai_giam_gia, gia_tri_giam, hoa_don_toi_thieu,
     thoi_gian_bat_dau, thoi_gian_ket_thuc, trang_thai)
VALUES
    ('Ưu đãi mẫu 10% tại A', 'PHAN_TRAM', 10, 30000,
     '2026-11-14 00:00:00', '2026-11-14 23:59:59', 'DA_CONG_BO');

SET @km_a = LAST_INSERT_ID();

INSERT INTO chuong_trinh_khuyen_mai
    (ten_chuong_trinh, loai_giam_gia, gia_tri_giam, hoa_don_toi_thieu,
     thoi_gian_bat_dau, thoi_gian_ket_thuc, trang_thai)
VALUES
    ('Giảm 10% cho hóa đơn từ 40.000 đồng tại B', 'PHAN_TRAM', 10, 40000,
     '2026-11-14 08:00:00', '2026-11-14 18:00:00', 'DA_CONG_BO');

SET @km_b = LAST_INSERT_ID();

INSERT INTO ap_dung_khuyen_mai_chi_nhanh
    (id_chuong_trinh_khuyen_mai, id_chi_nhanh)
VALUES
    (@km_a, @cn_a),
    (@km_b, @cn_b);


-- 06. Ca làm việc, phân công và phiên thu ngân

INSERT INTO ca_lam_viec
    (id_chi_nhanh, ngay_lam_viec, loai_ca, ten_ca, gio_bat_dau, gio_ket_thuc, trang_thai)
VALUES
    (@cn_a, '2026-11-14', 'SANG', 'Ca sáng',  '2026-11-14 06:00:00', '2026-11-14 14:00:00', 'KET_THUC'),
    (@cn_a, '2026-11-14', 'CHIEU', 'Ca chiều', '2026-11-14 14:00:00', '2026-11-14 18:00:00', 'DU_KIEN'),
    (@cn_a, '2026-11-14', 'TOI', 'Ca tối',   '2026-11-14 18:00:00', '2026-11-14 22:00:00', 'DU_KIEN'),
    (@cn_b, '2026-11-14', 'SANG', 'Ca sáng',  '2026-11-14 06:00:00', '2026-11-14 14:00:00', 'KET_THUC');

SET @ca_a_sang = (
    SELECT id FROM ca_lam_viec
    WHERE id_chi_nhanh = @cn_a AND ngay_lam_viec = '2026-11-14' AND loai_ca = 'SANG'
);
SET @ca_a_chieu = (
    SELECT id FROM ca_lam_viec
    WHERE id_chi_nhanh = @cn_a AND ngay_lam_viec = '2026-11-14' AND loai_ca = 'CHIEU'
);
SET @ca_b_sang = (
    SELECT id FROM ca_lam_viec
    WHERE id_chi_nhanh = @cn_b AND ngay_lam_viec = '2026-11-14' AND loai_ca = 'SANG'
);

INSERT INTO phan_cong_ca (id_ca_lam_viec, id_tai_khoan, nhiem_vu, la_thu_ngan_chinh)
VALUES
    (@ca_a_sang,  @tn_a, 'THU_NGAN', 1),
    (@ca_b_sang,  @tn_b, 'THU_NGAN', 1),
    (@ca_a_chieu, @tn_a, 'THU_NGAN', 1);

SET @pc_a = (
    SELECT id FROM phan_cong_ca
    WHERE id_ca_lam_viec = @ca_a_sang AND id_tai_khoan = @tn_a
);
SET @pc_b = (
    SELECT id FROM phan_cong_ca
    WHERE id_ca_lam_viec = @ca_b_sang AND id_tai_khoan = @tn_b
);

INSERT INTO phien_thu_ngan
    (id_phan_cong_ca, id_ca_lam_viec, thoi_gian_mo, thoi_gian_dong, tien_dau_ca,
     tien_du_kien_cuoi_ca, tien_thuc_te, tien_chenh_lech, trang_thai,
     id_nguoi_doi_soat, thoi_gian_doi_soat)
VALUES
    (@pc_a, @ca_a_sang, '2026-11-14 06:00:00', '2026-11-14 14:00:00',
     200000, 227000, 227000, 0, 'DA_DOI_SOAT', @ql_a, '2026-11-14 14:05:00');

SET @phien_a = LAST_INSERT_ID();

INSERT INTO phien_thu_ngan
    (id_phan_cong_ca, id_ca_lam_viec, thoi_gian_mo, thoi_gian_dong, tien_dau_ca,
     tien_du_kien_cuoi_ca, tien_thuc_te, tien_chenh_lech, trang_thai,
     id_nguoi_doi_soat, thoi_gian_doi_soat)
VALUES
    (@pc_b, @ca_b_sang, '2026-11-14 06:00:00', '2026-11-14 14:00:00',
     150000, 158000, 157000, -1000, 'DA_DOI_SOAT', @ql_b, '2026-11-14 14:08:00');

SET @phien_b = LAST_INSERT_ID();

INSERT INTO cham_cong_ca (id_phan_cong_ca,id_ca_lam_viec,id_phien_thu_ngan,thoi_gian_vao,thoi_gian_ra)
SELECT id_phan_cong_ca,id_ca_lam_viec,id,thoi_gian_mo,thoi_gian_dong
FROM phien_thu_ngan WHERE id IN (@phien_a,@phien_b);
UPDATE ca_lam_viec SET trang_thai='KET_THUC' WHERE id IN (@ca_a_sang,@ca_b_sang);
-- Mã QR được cấp khi cửa hàng trưởng lưu phân công; không dùng làm mật khẩu.



-- 07. Ba hóa đơn: tiền mặt có ưu đãi, QR có ưu đãi, khách lẻ tiền mặt

INSERT INTO hoa_don
    (so_hoa_don, id_phien_thu_ngan, id_thu_ngan, id_khach_hang, id_chuong_trinh_khuyen_mai,
     tong_tien_hang, tong_giam_gia, tien_phai_thanh_toan, trang_thai,
     ma_yeu_cau, thoi_gian_tao, thoi_gian_hoan_tat)
VALUES
    ('DEMO-HD001', @phien_a, @tn_a, @kh_1, @km_a, 30000, 3000, 27000, 'DA_THANH_TOAN',
     'DEMO-REQ001', '2026-11-14 08:00:00', '2026-11-14 08:01:00'),
    ('DEMO-HD002', @phien_b, @tn_b, @kh_2, @km_b, 40000, 4000, 36000, 'DA_THANH_TOAN',
     'DEMO-REQ002', '2026-11-14 11:30:00', '2026-11-14 11:32:00'),
    ('DEMO-HD003', @phien_b, @tn_b, NULL, NULL, 8000, 0, 8000, 'DA_THANH_TOAN',
     'DEMO-REQ003', '2026-11-14 12:00:00', '2026-11-14 12:01:00');

SET @hd_1 = (SELECT id FROM hoa_don WHERE so_hoa_don = 'DEMO-HD001');
SET @hd_2 = (SELECT id FROM hoa_don WHERE so_hoa_don = 'DEMO-HD002');
SET @hd_3 = (SELECT id FROM hoa_don WHERE so_hoa_don = 'DEMO-HD003');

INSERT INTO chi_tiet_hoa_don
    (id_hoa_don, id_san_pham, so_luong, don_gia, thanh_tien)
VALUES
    (@hd_1, @nuoc, 3, 10000, 30000),
    (@hd_2, @banh, 2, 12000, 24000),
    (@hd_2, @mi,   2,  8000, 16000),
    (@hd_3, @mi,   1,  8000,  8000);

INSERT INTO thanh_toan
    (id_hoa_don, phuong_thuc, so_tien_thanh_toan, so_tien_khach_dua,
     so_tien_tra_lai, trang_thai, id_nguoi_xac_nhan, thoi_gian_xac_nhan)
VALUES
    (@hd_1, 'TIEN_MAT', 27000, 50000, 23000, 'DA_XAC_NHAN', @tn_a, '2026-11-14 08:01:00'),
    (@hd_2, 'QR',       36000, 36000,     0, 'DA_XAC_NHAN', @tn_b, '2026-11-14 11:32:00'),
    (@hd_3, 'TIEN_MAT',  8000, 10000,  2000, 'DA_XAC_NHAN', @tn_b, '2026-11-14 12:01:00');

INSERT INTO lich_su_tich_diem
    (id_khach_hang, id_hoa_don, id_chinh_sach_tich_diem, so_diem_cong, thoi_gian_tao)
VALUES
    (@kh_1, @hd_1, @cs_diem, 27, '2026-11-14 08:01:00'),
    (@kh_2, @hd_2, @cs_diem, 36, '2026-11-14 11:32:00');


-- 08. Điều chuyển: hai phiếu đã nhận, một phiếu chờ duyệt

INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat,
     id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao,
     id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_xac_nhan_chiu_phi,
     thoi_gian_xac_nhan_chiu_phi, trang_thai, thoi_gian_tao, thoi_gian_duyet,
     thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat)
VALUES
    ('DEMO-DC001', 'DC-REQ-001', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, @ql_b, @ql_a, @ql_b, @ql_b, '2026-11-14 09:10:00', 'DA_NHAN',
     '2026-11-14 09:00:00', '2026-11-14 09:10:00',
     '2026-11-14 10:00:00', '2026-11-14 11:00:00', '2026-11-14 11:00:00'),
    ('DEMO-DC002', 'DC-REQ-002', 'CHUYEN_DI', 'BEN_NHAN', @cn_a, @cn_b, @ql_a, @ql_b, @ql_a, @ql_b, @ql_b, '2026-11-14 09:25:00', 'DA_NHAN',
     '2026-11-14 09:15:00', '2026-11-14 09:25:00',
     '2026-11-14 10:10:00', '2026-11-14 11:10:00', '2026-11-14 11:10:00'),
    ('DEMO-DC003', 'DC-REQ-003', 'CHUYEN_DI', 'BEN_XUAT', @cn_b, @cn_a, @ql_b, NULL, NULL, NULL, NULL, NULL, 'CHO_DUYET',
     '2026-11-14 13:00:00', NULL, NULL, NULL, NULL);

SET @dc_1 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC001');
SET @dc_2 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC002');
SET @dc_3 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC003');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong)
VALUES
    (@dc_1, @nuoc, 5, 5, 5, 5, 0),
    (@dc_2, @banh, 4, 4, 4, 4, 0),
    (@dc_3, @mi,   2, NULL, NULL, NULL, NULL);

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, ten_don_vi_van_chuyen,
     ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi,
     ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_1, 'THUE_NGOAI', 'Vận chuyển mẫu', 'DEMO-VD001',
     '2026-11-14 10:00:00', '2026-11-14 11:00:00', @cn_a, 'BEN_XUAT', 'DA_THANH_TOAN'),
    (@dc_2, 'THUE_NGOAI', 'Giao hàng mẫu',  'DEMO-VD002',
     '2026-11-14 10:10:00', '2026-11-14 11:10:00', @cn_b, 'BEN_NHAN', 'DA_THANH_TOAN');

SET @vc_1 = (SELECT id FROM van_chuyen WHERE ma_van_don = 'DEMO-VD001');
SET @vc_2 = (SELECT id FROM van_chuyen WHERE ma_van_don = 'DEMO-VD002');

INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te,
     id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_1, 'CUOC_GIAO_HANG', 15000, 15000, @ql_a, '2026-11-14 11:05:00'),
    (@vc_2, 'CUOC_GIAO_HANG', 12000, 14000, @ql_b, '2026-11-14 11:15:00');


-- 09. Tồn kho cuối kỳ và lịch sử biến động ngày 14/11

INSERT INTO ton_kho
    (id_chi_nhanh, id_san_pham, so_luong_hien_co, nguong_canh_bao, thoi_gian_cap_nhat)
VALUES
    (@cn_a, @nuoc, 12, 3, '2026-11-14 10:00:00'),
    (@cn_b, @nuoc,  5, 3, '2026-11-14 11:00:00'),
    (@cn_a, @banh,  6, 3, '2026-11-14 10:10:00'),
    (@cn_b, @banh,  4, 3, '2026-11-14 11:32:00'),
    (@cn_b, @mi,    3, 4, '2026-11-14 12:01:00'),
    (@cn_a, @tra,   8, 2, '2026-11-14 06:00:00'),
    (@cn_a, @mily,  0, 2, '2026-11-14 06:00:00');

SET @k_a_nuoc = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc);
SET @k_b_nuoc = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc);
SET @k_a_banh = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh);
SET @k_b_banh = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @banh);
SET @k_b_mi   = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi);
SET @k_a_tra  = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra);

INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu,
     id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'NHAP_KHO',         20, 'DEMO-NK001', @ql_a, '2026-11-14 06:00:00'),
    (@k_a_banh, 'NHAP_KHO',         10, 'DEMO-NK002', @ql_a, '2026-11-14 06:00:00'),
    (@k_b_banh, 'NHAP_KHO',          2, 'DEMO-NK003', @ql_b, '2026-11-14 06:00:00'),
    (@k_b_mi,   'NHAP_KHO',          6, 'DEMO-NK004', @ql_b, '2026-11-14 06:00:00'),
    (@k_a_tra,  'NHAP_KHO',          8, 'DEMO-NK005', @ql_a, '2026-11-14 06:00:00'),
    (@k_a_nuoc, 'BAN_HANG',         -3, 'DEMO-HD001', @tn_a, '2026-11-14 08:01:00'),
    (@k_a_nuoc, 'XUAT_DIEU_CHUYEN', -5, 'DEMO-DC001', @ql_a, '2026-11-14 10:00:00'),
    (@k_a_banh, 'XUAT_DIEU_CHUYEN', -4, 'DEMO-DC002', @ql_a, '2026-11-14 10:10:00'),
    (@k_b_nuoc, 'NHAN_DIEU_CHUYEN',  5, 'DEMO-DC001', @ql_b, '2026-11-14 11:00:00'),
    (@k_b_banh, 'NHAN_DIEU_CHUYEN',  4, 'DEMO-DC002', @ql_b, '2026-11-14 11:10:00'),
    (@k_b_banh, 'BAN_HANG',         -2, 'DEMO-HD002', @tn_b, '2026-11-14 11:32:00'),
    (@k_b_mi,   'BAN_HANG',         -2, 'DEMO-HD002', @tn_b, '2026-11-14 11:32:00'),
    (@k_b_mi,   'BAN_HANG',         -1, 'DEMO-HD003', @tn_b, '2026-11-14 12:01:00');


-- 10. Thông báo và lịch sử thao tác

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao,
     doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@tn_a, 'Ưu đãi tại chi nhánh A', 'Giảm 10% cho hóa đơn từ 30.000 đồng.',
     'KHUYEN_MAI', 'chuong_trinh_khuyen_mai', @km_a, '2026-11-14 06:00:00'),
    (@tn_b, 'Ưu đãi tại chi nhánh B', 'Giảm 10% cho hóa đơn từ 40.000 đồng.',
     'KHUYEN_MAI', 'chuong_trinh_khuyen_mai', @km_b, '2026-11-14 08:00:00'),
    (@admin, 'Chi nhánh B đã nhận hàng', 'Đã nhận đủ 5 chai nước theo phiếu DEMO-DC001.',
     'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_1, '2026-11-14 11:00:00'),
    (@admin, 'Có yêu cầu điều chuyển mới', 'Chi nhánh B đề nghị chuyển 2 gói mì sang A.',
     'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_3, '2026-11-14 13:00:00'),
    (@ql_a, 'Phiếu DEMO-DC003 chờ duyệt', 'Vui lòng kiểm tra đề xuất chuyển 2 gói mì từ B sang A.',
     'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_3, '2026-11-14 13:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong,
     id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_1,
     'Đã nhận đủ 5 chai nước.', '2026-11-14 11:00:00'),
    (@ql_b, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_2,
     'Đã nhận đủ 4 gói bánh quy.', '2026-11-14 11:10:00'),
    (@tn_b, 'XAC_NHAN_QR', 'hoa_don', @hd_2,
     'Thu ngân đã xác nhận nhận 36.000 đồng qua QR.', '2026-11-14 11:32:00');

-- 11. DU LIEU DEMO DIEU CHUYEN V2 (01-14/12/2026).
-- CHI DUNG CHO CSDL DEMO MOI; KHONG CHAY TREN CSDL DANG SU DUNG.
-- So luong ton goc duoc giu nguyen; cac dot nhap/di chuyen moi co lich su day du.
START TRANSACTION;
SET @k_a_nuoc = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc);
SET @k_a_tra = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra);
SET @k_a_banh = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh);
INSERT INTO ton_kho
    (id_chi_nhanh, id_san_pham, so_luong_hien_co, nguong_canh_bao, thoi_gian_cap_nhat)
VALUES
    (@cn_a, @mi, 0, 3, '2026-12-01 07:00:00');

SET @k_a_mi = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi);
SET @k_a_mily = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mily);
SET @k_b_nuoc = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc);
INSERT INTO ton_kho
    (id_chi_nhanh, id_san_pham, so_luong_hien_co, nguong_canh_bao, thoi_gian_cap_nhat)
VALUES
    (@cn_b, @tra, 0, 3, '2026-12-01 07:00:00');

SET @k_b_tra = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra);
SET @k_b_banh = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @banh);
SET @k_b_mi = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi);
INSERT INTO ton_kho
    (id_chi_nhanh, id_san_pham, so_luong_hien_co, nguong_canh_bao, thoi_gian_cap_nhat)
VALUES
    (@cn_b, @mily, 0, 3, '2026-12-01 07:00:00');

SET @k_b_mily = (SELECT id FROM ton_kho WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mily);
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (55), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'NHAP_KHO', 55, 'DEMO-NK-V2-A', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_a, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (70), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_tra, 'NHAP_KHO', 70, 'DEMO-NK-V2-A', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_a, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (60), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_banh, 'NHAP_KHO', 60, 'DEMO-NK-V2-A', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_a, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (12), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mi, 'NHAP_KHO', 12, 'DEMO-NK-V2-A', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_a, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (40), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mily;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mily, 'NHAP_KHO', 40, 'DEMO-NK-V2-A', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_a, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (110), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_nuoc, 'NHAP_KHO', 110, 'DEMO-NK-V2-B', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_b, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (60), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_tra, 'NHAP_KHO', 60, 'DEMO-NK-V2-B', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_b, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (40), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_banh, 'NHAP_KHO', 40, 'DEMO-NK-V2-B', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_b, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (95), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mi, 'NHAP_KHO', 95, 'DEMO-NK-V2-B', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_b, '2026-12-01 08:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (80), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-01 08:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mily;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mily, 'NHAP_KHO', 80, 'DEMO-NK-V2-B', 'Nhập bổ sung hàng đầu tháng để kiểm thử điều chuyển', @ql_b, '2026-12-01 08:00:00');


-- DEMO-DC004: DA_NHAN | B -> A | Bổ sung nước và mì cho A
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC004', 'DC-REQ-004', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_b, @cn_a, @ql_a, @ql_b, @ql_b, @ql_a, NULL, NULL, NULL, @ql_b, '2026-12-02 09:00:00', NULL, NULL, 'DA_NHAN', '2026-12-02', 'BINH_THUONG', '2026-12-02 08:00:00', '2026-12-02 09:00:00', '2026-12-02 10:00:00', '2026-12-02 12:00:00', '2026-12-02 12:00:00', 'Bổ sung nước và mì cho A');

SET @dc_4 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC004');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_4, 'Bổ sung nước và mì cho A', '2026-12-02 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC004: Bổ sung nước và mì cho A', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_4, '2026-12-02 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_4, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-02 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_4, @nuoc, 30, 25, 'Điều chỉnh để giữ hàng phục vụ bán tại kho xuất', 25, 25, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (25), thoi_gian_cap_nhat = '2026-12-02 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-25), so_luong_da_giu = so_luong_da_giu + (-25), thoi_gian_cap_nhat = '2026-12-02 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_nuoc, 'XUAT_DIEU_CHUYEN', -25, 'DEMO-DC004', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-02 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (25), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-02 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'NHAN_DIEU_CHUYEN', 25, 'DEMO-DC004', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-02 12:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_4, @mi, 20, 20, NULL, 20, 20, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (20), thoi_gian_cap_nhat = '2026-12-02 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-20), so_luong_da_giu = so_luong_da_giu + (-20), thoi_gian_cap_nhat = '2026-12-02 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mi, 'XUAT_DIEU_CHUYEN', -20, 'DEMO-DC004', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-02 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (20), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-02 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mi, 'NHAN_DIEU_CHUYEN', 20, 'DEMO-DC004', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-02 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_4, 'NOI_BO', NULL, NULL, 'Nhân viên giao hàng mẫu', 'Xe máy', NULL, '2026-12-02 10:00:00', '2026-12-02 12:00:00', @cn_a, 'BEN_NHAN', 'DA_THANH_TOAN');

SET @vc_4 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_4);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_4, 'HO_TRO_XANG_XE', 25000, 25000, 'Chi phí demo', @ql_a, '2026-12-02 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_4, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-02 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Hàng đang vận chuyển', 'DEMO-DC004: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_4, '2026-12-02 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_4, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-02 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Đã kiểm nhận hàng', 'DEMO-DC004: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_4, '2026-12-02 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_4, 'Ghi nhận chi phí thực tế 25000 đồng.', '2026-12-02 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC004: DA_NHAN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_4, '2026-12-02 12:00:00');


-- DEMO-DC005: DA_NHAN | A -> B | Cân bằng hàng bán chậm
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC005', 'DC-REQ-005', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, @ql_b, @ql_a, @ql_b, NULL, NULL, NULL, @ql_b, '2026-12-03 09:00:00', NULL, NULL, 'DA_NHAN', '2026-12-03', 'BINH_THUONG', '2026-12-03 08:00:00', '2026-12-03 09:00:00', '2026-12-03 10:00:00', '2026-12-03 12:00:00', '2026-12-03 12:00:00', 'Cân bằng hàng bán chậm');

SET @dc_5 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC005');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_5, 'Cân bằng hàng bán chậm', '2026-12-03 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC005: Cân bằng hàng bán chậm', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_5, '2026-12-03 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_5, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-03 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_5, @tra, 20, 20, NULL, 20, 20, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (20), thoi_gian_cap_nhat = '2026-12-03 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-20), so_luong_da_giu = so_luong_da_giu + (-20), thoi_gian_cap_nhat = '2026-12-03 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_tra, 'XUAT_DIEU_CHUYEN', -20, 'DEMO-DC005', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-03 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (20), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-03 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_tra, 'NHAN_DIEU_CHUYEN', 20, 'DEMO-DC005', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-03 12:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_5, @banh, 15, 15, NULL, 15, 15, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (15), thoi_gian_cap_nhat = '2026-12-03 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-15), so_luong_da_giu = so_luong_da_giu + (-15), thoi_gian_cap_nhat = '2026-12-03 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_banh, 'XUAT_DIEU_CHUYEN', -15, 'DEMO-DC005', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-03 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (15), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-03 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_banh, 'NHAN_DIEU_CHUYEN', 15, 'DEMO-DC005', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-03 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_5, 'THUE_NGOAI', NULL, 'Đơn vị giao hàng mẫu', NULL, NULL, 'DEMO-VD005', '2026-12-03 10:00:00', '2026-12-03 12:00:00', @cn_a, 'BEN_XUAT', 'DA_THANH_TOAN');

SET @vc_5 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_5);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_5, 'CUOC_GIAO_HANG', 35000, 40000, 'Chi phí demo', @ql_a, '2026-12-03 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_5, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-03 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Hàng đang vận chuyển', 'DEMO-DC005: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_5, '2026-12-03 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_5, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-03 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Đã kiểm nhận hàng', 'DEMO-DC005: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_5, '2026-12-03 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_5, 'Ghi nhận chi phí thực tế 40000 đồng.', '2026-12-03 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC005: DA_NHAN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_5, '2026-12-03 12:00:00');


-- DEMO-DC006: DA_NHAN | B -> A | Bổ sung mì ly và nước
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC006', 'DC-REQ-006', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_b, @cn_a, @ql_a, @ql_b, @ql_b, @ql_a, NULL, NULL, NULL, @ql_b, '2026-12-04 09:00:00', NULL, NULL, 'DA_NHAN', '2026-12-04', 'BINH_THUONG', '2026-12-04 08:00:00', '2026-12-04 09:00:00', '2026-12-04 10:00:00', '2026-12-04 12:00:00', '2026-12-04 12:00:00', 'Bổ sung mì ly và nước');

SET @dc_6 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC006');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_6, 'Bổ sung mì ly và nước', '2026-12-04 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC006: Bổ sung mì ly và nước', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_6, '2026-12-04 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_6, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-04 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_6, @mily, 20, 20, NULL, 20, 20, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (20), thoi_gian_cap_nhat = '2026-12-04 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mily;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-20), so_luong_da_giu = so_luong_da_giu + (-20), thoi_gian_cap_nhat = '2026-12-04 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mily;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mily, 'XUAT_DIEU_CHUYEN', -20, 'DEMO-DC006', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-04 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (20), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-04 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mily;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mily, 'NHAN_DIEU_CHUYEN', 20, 'DEMO-DC006', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-04 12:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_6, @nuoc, 15, 15, NULL, 15, 15, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (15), thoi_gian_cap_nhat = '2026-12-04 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-15), so_luong_da_giu = so_luong_da_giu + (-15), thoi_gian_cap_nhat = '2026-12-04 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_nuoc, 'XUAT_DIEU_CHUYEN', -15, 'DEMO-DC006', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-04 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (15), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-04 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'NHAN_DIEU_CHUYEN', 15, 'DEMO-DC006', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-04 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_6, 'THUE_NGOAI', NULL, 'Đơn vị giao hàng mẫu', NULL, NULL, 'DEMO-VD006', '2026-12-04 10:00:00', '2026-12-04 12:00:00', @cn_a, 'BEN_NHAN', 'DA_THANH_TOAN');

SET @vc_6 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_6);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_6, 'CUOC_GIAO_HANG', 30000, 30000, 'Chi phí demo', @ql_a, '2026-12-04 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_6, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-04 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Hàng đang vận chuyển', 'DEMO-DC006: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_6, '2026-12-04 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_6, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-04 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Đã kiểm nhận hàng', 'DEMO-DC006: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_6, '2026-12-04 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_6, 'Ghi nhận chi phí thực tế 30000 đồng.', '2026-12-04 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC006: DA_NHAN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_6, '2026-12-04 12:00:00');


-- DEMO-DC007: DA_NHAN | A -> B | Đã đối soát: thiếu 1, hỏng 1 gói bánh
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC007', 'DC-REQ-007', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, @ql_b, @ql_a, @ql_b, NULL, NULL, NULL, @ql_b, '2026-12-05 09:00:00', NULL, NULL, 'DA_NHAN', '2026-12-05', 'BINH_THUONG', '2026-12-05 08:00:00', '2026-12-05 09:00:00', '2026-12-05 10:00:00', '2026-12-05 12:00:00', '2026-12-05 15:00:00', 'Đã đối soát: thiếu 1, hỏng 1 gói bánh');

SET @dc_7 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC007');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_7, 'Đã đối soát: thiếu 1, hỏng 1 gói bánh', '2026-12-05 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC007: Đã đối soát: thiếu 1, hỏng 1 gói bánh', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, '2026-12-05 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-05 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_7, @banh, 12, 12, NULL, 12, 10, 1, 'Đếm thực tế có hàng thiếu hoặc hỏng');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (12), thoi_gian_cap_nhat = '2026-12-05 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-12), so_luong_da_giu = so_luong_da_giu + (-12), thoi_gian_cap_nhat = '2026-12-05 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_banh, 'XUAT_DIEU_CHUYEN', -12, 'DEMO-DC007', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-05 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (10), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-05 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_banh, 'NHAN_DIEU_CHUYEN', 10, 'DEMO-DC007', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-05 12:00:00');

SET @ctdc_7_banh = (SELECT id FROM chi_tiet_dieu_chuyen WHERE id_phieu_dieu_chuyen = @dc_7 AND id_san_pham = @banh);
INSERT INTO xu_ly_chenh_lech
    (id_chi_tiet_dieu_chuyen, loai_chenh_lech, so_luong_xu_ly, phuong_an_xu_ly, id_chi_nhanh_kiem_chung, id_nguoi_xac_minh, thoi_gian_xac_minh, id_nguoi_xu_ly, ly_do, bang_chung, ma_yeu_cau, thoi_gian_xu_ly)
VALUES
    (@ctdc_7_banh, 'THIEU', 1, 'TIM_LAI_KHO_XUAT', @cn_a, @ql_a, '2026-12-05 14:00:00', @admin, 'Kiểm đếm lại, 1 gói còn tại kho A; xác nhận hàng tốt.', 'Biên bản kiểm đếm mẫu BB-DC007-A', 'DC007-XL-1', '2026-12-05 15:00:00'),
    (@ctdc_7_banh, 'HONG', 1, 'HUY_HANG', @cn_b, @ql_b, '2026-12-05 14:15:00', @admin, 'Xác nhận 1 gói rách bao bì đã hủy, không nhập tồn bán.', 'Biên bản hủy mẫu BB-DC007-B', 'DC007-XL-2', '2026-12-05 15:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (1), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-05 15:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_banh, 'DIEU_CHINH', 1, 'DEMO-DC007', 'Hoàn tồn 1 gói tốt được xác minh còn tại kho xuất', @admin, '2026-12-05 15:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_7, @tra, 10, 10, NULL, 10, 10, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (10), thoi_gian_cap_nhat = '2026-12-05 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-10), so_luong_da_giu = so_luong_da_giu + (-10), thoi_gian_cap_nhat = '2026-12-05 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_tra, 'XUAT_DIEU_CHUYEN', -10, 'DEMO-DC007', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-05 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (10), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-05 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_tra, 'NHAN_DIEU_CHUYEN', 10, 'DEMO-DC007', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-05 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_7, 'NOI_BO', NULL, NULL, 'Nhân viên giao hàng mẫu', 'Xe máy', NULL, '2026-12-05 10:00:00', '2026-12-05 12:00:00', @cn_a, 'BEN_XUAT', 'DA_THANH_TOAN');

SET @vc_7 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_7);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_7, 'HO_TRO_XANG_XE', 20000, 22000, 'Chi phí demo', @ql_a, '2026-12-05 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_7, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-05 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Hàng đang vận chuyển', 'DEMO-DC007: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, '2026-12-05 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_7, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-05 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Đã kiểm nhận hàng', 'DEMO-DC007: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, '2026-12-05 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Phiếu có chênh lệch', 'DEMO-DC007: có hàng thiếu/hỏng cần đối soát.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, '2026-12-05 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@admin, 'XU_LY_CHENH_LECH', 'phieu_dieu_chuyen', @dc_7, 'Đã xác minh 1 gói còn ở kho A và hủy 1 gói hỏng tại B. Đóng phiếu.', '2026-12-05 15:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_7, 'Ghi nhận chi phí thực tế 22000 đồng.', '2026-12-05 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC007: DA_NHAN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_7, '2026-12-05 15:00:00');


-- DEMO-DC008: CHO_XU_LY | B -> A | Thiếu 1 và hỏng 1 chai, chờ xác minh
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC008', 'DC-REQ-008', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_b, @cn_a, @ql_a, @ql_b, @ql_b, @ql_a, NULL, NULL, NULL, @ql_b, '2026-12-07 09:00:00', NULL, NULL, 'CHO_XU_LY', '2026-12-07', 'KHAN_CAP', '2026-12-07 08:00:00', '2026-12-07 09:00:00', '2026-12-07 10:00:00', '2026-12-07 12:00:00', NULL, 'Thiếu 1 và hỏng 1 chai, chờ xác minh');

SET @dc_8 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC008');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_8, 'Thiếu 1 và hỏng 1 chai, chờ xác minh', '2026-12-07 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC008: Thiếu 1 và hỏng 1 chai, chờ xác minh', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, '2026-12-07 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-07 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_8, @nuoc, 20, 20, NULL, 20, 18, 1, 'Đếm thực tế có hàng thiếu hoặc hỏng');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (20), thoi_gian_cap_nhat = '2026-12-07 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-20), so_luong_da_giu = so_luong_da_giu + (-20), thoi_gian_cap_nhat = '2026-12-07 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_nuoc, 'XUAT_DIEU_CHUYEN', -20, 'DEMO-DC008', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-07 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (18), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-07 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'NHAN_DIEU_CHUYEN', 18, 'DEMO-DC008', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-07 12:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_8, @mi, 10, 10, NULL, 10, 10, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (10), thoi_gian_cap_nhat = '2026-12-07 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-10), so_luong_da_giu = so_luong_da_giu + (-10), thoi_gian_cap_nhat = '2026-12-07 10:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mi, 'XUAT_DIEU_CHUYEN', -10, 'DEMO-DC008', 'Xuất hàng theo phiếu điều chuyển', @ql_b, '2026-12-07 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (10), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-07 12:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mi, 'NHAN_DIEU_CHUYEN', 10, 'DEMO-DC008', 'Nhập hàng tốt thực nhận', @ql_a, '2026-12-07 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_8, 'THUE_NGOAI', NULL, 'Đơn vị giao hàng mẫu', NULL, NULL, 'DEMO-VD008', '2026-12-07 10:00:00', '2026-12-07 12:00:00', @cn_a, 'BEN_NHAN', 'CHUA_THANH_TOAN');

SET @vc_8 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_8);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_8, 'CUOC_GIAO_HANG', 40000, 42000, 'Chi phí demo', @ql_a, '2026-12-07 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_8, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-07 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Hàng đang vận chuyển', 'DEMO-DC008: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, '2026-12-07 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_8, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-07 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Đã kiểm nhận hàng', 'DEMO-DC008: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, '2026-12-07 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Phiếu có chênh lệch', 'DEMO-DC008: có hàng thiếu/hỏng cần đối soát.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, '2026-12-07 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_8, 'Ghi nhận chi phí thực tế 42000 đồng.', '2026-12-07 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC008: CHO_XU_LY.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_8, '2026-12-07 12:00:00');


-- DEMO-DC009: DANG_VAN_CHUYEN | A -> B | Đã bàn giao, chưa kiểm nhận
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC009', 'DC-REQ-009', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, @ql_b, @ql_a, NULL, NULL, NULL, NULL, @ql_b, '2026-12-08 09:00:00', NULL, NULL, 'DANG_VAN_CHUYEN', '2026-12-09', 'BINH_THUONG', '2026-12-08 08:00:00', '2026-12-08 09:00:00', '2026-12-08 10:00:00', NULL, NULL, 'Đã bàn giao, chưa kiểm nhận');

SET @dc_9 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC009');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_9, 'Đã bàn giao, chưa kiểm nhận', '2026-12-08 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC009: Đã bàn giao, chưa kiểm nhận', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_9, '2026-12-08 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_9, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-08 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_9, @tra, 10, 10, NULL, 10, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (10), thoi_gian_cap_nhat = '2026-12-08 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-10), so_luong_da_giu = so_luong_da_giu + (-10), thoi_gian_cap_nhat = '2026-12-08 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_tra, 'XUAT_DIEU_CHUYEN', -10, 'DEMO-DC009', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-08 10:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_9, @banh, 8, 8, NULL, 8, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (8), thoi_gian_cap_nhat = '2026-12-08 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-8), so_luong_da_giu = so_luong_da_giu + (-8), thoi_gian_cap_nhat = '2026-12-08 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_banh, 'XUAT_DIEU_CHUYEN', -8, 'DEMO-DC009', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-08 10:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_9, 'NOI_BO', NULL, NULL, 'Nhân viên giao hàng mẫu', 'Xe máy', NULL, '2026-12-08 10:00:00', NULL, @cn_a, 'BEN_XUAT', 'CHUA_THANH_TOAN');

SET @vc_9 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_9);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_9, 'HO_TRO_XANG_XE', 18000, NULL, 'Chưa phát sinh chi phí thực tế', @ql_a, '2026-12-08 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_9, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-08 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Hàng đang vận chuyển', 'DEMO-DC009: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_9, '2026-12-08 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC009: DANG_VAN_CHUYEN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_9, '2026-12-08 10:00:00');


-- DEMO-DC010: DA_DUYET | B -> A | Đã giữ hàng, chờ xuất
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC010', 'DC-REQ-010', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_b, @cn_a, @ql_a, @ql_b, NULL, NULL, NULL, NULL, NULL, @ql_b, '2026-12-09 09:00:00', NULL, NULL, 'DA_DUYET', '2026-12-10', 'BINH_THUONG', '2026-12-09 08:00:00', '2026-12-09 09:00:00', NULL, NULL, NULL, 'Đã giữ hàng, chờ xuất');

SET @dc_10 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC010');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_10, 'Đã giữ hàng, chờ xuất', '2026-12-09 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC010: Đã giữ hàng, chờ xuất', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_10, '2026-12-09 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_10, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-09 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_10, @nuoc, 20, 15, 'Điều chỉnh để giữ hàng phục vụ bán tại kho xuất', NULL, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (15), thoi_gian_cap_nhat = '2026-12-09 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_10, @mi, 25, 20, 'Điều chỉnh để giữ hàng phục vụ bán tại kho xuất', NULL, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (20), thoi_gian_cap_nhat = '2026-12-09 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Phiếu đã được duyệt', 'DEMO-DC010: hàng đã được giữ, chờ xuất.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_10, '2026-12-09 09:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC010: DA_DUYET.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_10, '2026-12-09 09:00:00');


-- DEMO-DC011: DA_DUYET | A -> B | Chờ đóng gói và bàn giao
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC011', 'DC-REQ-011', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, @ql_b, NULL, NULL, NULL, NULL, NULL, @ql_b, '2026-12-10 09:00:00', NULL, NULL, 'DA_DUYET', '2026-12-11', 'BINH_THUONG', '2026-12-10 08:00:00', '2026-12-10 09:00:00', NULL, NULL, NULL, 'Chờ đóng gói và bàn giao');

SET @dc_11 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC011');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_11, 'Chờ đóng gói và bàn giao', '2026-12-10 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC011: Chờ đóng gói và bàn giao', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_11, '2026-12-10 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_11, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-10 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_11, @tra, 15, 10, 'Điều chỉnh để giữ hàng phục vụ bán tại kho xuất', NULL, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (10), thoi_gian_cap_nhat = '2026-12-10 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @tra;
INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_11, @banh, 10, 10, NULL, NULL, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (10), thoi_gian_cap_nhat = '2026-12-10 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @banh;
INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Phiếu đã được duyệt', 'DEMO-DC011: hàng đã được giữ, chờ xuất.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_11, '2026-12-10 09:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC011: DA_DUYET.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_11, '2026-12-10 09:00:00');


-- DEMO-DC012: CHO_DUYET | B -> A | A cần thêm mì cho cuối tuần
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC012', 'DC-REQ-012', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_b, @cn_a, @ql_a, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'CHO_DUYET', '2026-12-12', 'KHAN_CAP', '2026-12-11 08:00:00', NULL, NULL, NULL, NULL, 'A cần thêm mì cho cuối tuần');

SET @dc_12 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC012');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_12, 'A cần thêm mì cho cuối tuần', '2026-12-11 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC012: A cần thêm mì cho cuối tuần', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_12, '2026-12-11 08:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_12, @mi, 15, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_12, @mily, 10, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC012: CHO_DUYET.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_12, '2026-12-11 08:00:00');


-- DEMO-DC013: DA_TU_CHOI | A -> B | Yêu cầu vượt khả năng cung cấp
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC013', 'DC-REQ-013', 'YEU_CAU_NHAN', 'BEN_NHAN', @cn_a, @cn_b, @ql_b, @ql_a, NULL, NULL, NULL, NULL, 'Yêu cầu vượt khả năng cung cấp', NULL, NULL, NULL, NULL, 'DA_TU_CHOI', '2026-12-12', 'BINH_THUONG', '2026-12-12 08:00:00', '2026-12-12 09:00:00', NULL, NULL, NULL, 'Yêu cầu vượt khả năng cung cấp');

SET @dc_13 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC013');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_13, 'Yêu cầu vượt khả năng cung cấp', '2026-12-12 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Phiếu điều chuyển mới', 'DEMO-DC013: Yêu cầu vượt khả năng cung cấp', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_13, '2026-12-12 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TU_CHOI_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_13, 'Yêu cầu vượt khả năng cung cấp', '2026-12-12 09:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_13, @nuoc, 200, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC013: DA_TU_CHOI.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_13, '2026-12-12 09:00:00');


-- DEMO-DC014: DA_HUY | B -> A | Bên nhận không còn nhu cầu, đã giải phóng hàng giữ
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC014', 'DC-REQ-014', 'CHUYEN_DI', 'BEN_XUAT', @cn_b, @cn_a, @ql_b, @ql_a, NULL, NULL, @ql_a, '2026-12-12 11:00:00', 'Bên nhận không còn nhu cầu, đã giải phóng hàng giữ', @ql_a, '2026-12-12 09:00:00', NULL, NULL, 'DA_HUY', '2026-12-12', 'BINH_THUONG', '2026-12-12 08:00:00', '2026-12-12 09:00:00', NULL, NULL, NULL, 'Bên nhận không còn nhu cầu, đã giải phóng hàng giữ');

SET @dc_14 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC014');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_14, 'Bên nhận không còn nhu cầu, đã giải phóng hàng giữ', '2026-12-12 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Phiếu điều chuyển mới', 'DEMO-DC014: Bên nhận không còn nhu cầu, đã giải phóng hàng giữ', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_14, '2026-12-12 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_14, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-12 09:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'HUY_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_14, 'Bên nhận không còn nhu cầu, đã giải phóng hàng giữ', '2026-12-12 11:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_14, @tra, 12, 12, NULL, NULL, NULL, NULL, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (12), thoi_gian_cap_nhat = '2026-12-12 09:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (-12), thoi_gian_cap_nhat = '2026-12-12 11:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @tra;
INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC014: DA_HUY.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_14, '2026-12-12 11:00:00');


-- DEMO-DC015: BAN_NHAP | A -> B | Bản nháp chưa gửi
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC015', 'DC-REQ-015', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'BAN_NHAP', '2026-12-13', 'BINH_THUONG', '2026-12-13 08:00:00', NULL, NULL, NULL, NULL, 'Bản nháp chưa gửi');

SET @dc_15 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC015');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'LUU_NHAP', 'phieu_dieu_chuyen', @dc_15, 'Bản nháp chưa gửi', '2026-12-13 08:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_15, @mily, 10, NULL, NULL, NULL, NULL, NULL, NULL);


-- DEMO-DC016: DA_NHAN | A -> B | Điều phối phục vụ chương trình chung của chuỗi
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC016', 'DC-REQ-016', 'YEU_CAU_NHAN', 'CHUOI', @cn_a, @cn_b, @ql_b, @ql_a, @ql_a, @ql_b, NULL, NULL, NULL, @ql_a, '2026-12-13 09:00:00', @admin, '2026-12-13 09:15:00', 'DA_NHAN', '2026-12-13', 'BINH_THUONG', '2026-12-13 08:00:00', '2026-12-13 09:00:00', '2026-12-13 10:00:00', '2026-12-13 12:00:00', '2026-12-13 12:00:00', 'Điều phối phục vụ chương trình chung của chuỗi');

SET @dc_16 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC016');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_16, 'Điều phối phục vụ chương trình chung của chuỗi', '2026-12-13 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Phiếu điều chuyển mới', 'DEMO-DC016: Điều phối phục vụ chương trình chung của chuỗi', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_16, '2026-12-13 08:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'DUYET_DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_16, 'Đã xác nhận số lượng và bên chịu phí; giữ hàng tại kho xuất.', '2026-12-13 09:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@admin, 'XAC_NHAN_CHI_PHI', 'phieu_dieu_chuyen', @dc_16, 'Chuỗi chịu chi phí vận chuyển.', '2026-12-13 09:15:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_16, @nuoc, 12, 12, NULL, 12, 12, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (12), thoi_gian_cap_nhat = '2026-12-13 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-12), so_luong_da_giu = so_luong_da_giu + (-12), thoi_gian_cap_nhat = '2026-12-13 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_nuoc, 'XUAT_DIEU_CHUYEN', -12, 'DEMO-DC016', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-13 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (12), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-13 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @nuoc;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_nuoc, 'NHAN_DIEU_CHUYEN', 12, 'DEMO-DC016', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-13 12:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_16, @mi, 8, 8, NULL, 8, 8, 0, NULL);

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (0), so_luong_da_giu = so_luong_da_giu + (8), thoi_gian_cap_nhat = '2026-12-13 09:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi;
UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (-8), so_luong_da_giu = so_luong_da_giu + (-8), thoi_gian_cap_nhat = '2026-12-13 10:00:00' WHERE id_chi_nhanh = @cn_a AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_a_mi, 'XUAT_DIEU_CHUYEN', -8, 'DEMO-DC016', 'Xuất hàng theo phiếu điều chuyển', @ql_a, '2026-12-13 10:00:00');

UPDATE ton_kho SET so_luong_hien_co = so_luong_hien_co + (8), so_luong_da_giu = so_luong_da_giu + (0), thoi_gian_cap_nhat = '2026-12-13 12:00:00' WHERE id_chi_nhanh = @cn_b AND id_san_pham = @mi;
INSERT INTO bien_dong_kho
    (id_ton_kho, loai_bien_dong, so_luong_thay_doi, ma_chung_tu, ly_do, id_nguoi_thuc_hien, thoi_gian_tao)
VALUES
    (@k_b_mi, 'NHAN_DIEU_CHUYEN', 8, 'DEMO-DC016', 'Nhập hàng tốt thực nhận', @ql_b, '2026-12-13 12:00:00');

INSERT INTO van_chuyen
    (id_phieu_dieu_chuyen, phuong_thuc_van_chuyen, id_nhan_vien_van_chuyen, ten_don_vi_van_chuyen, ten_nguoi_van_chuyen, phuong_tien, ma_van_don, thoi_gian_bat_dau, thoi_gian_giao, id_chi_nhanh_chiu_phi, ben_chiu_phi, trang_thai_thanh_toan_phi)
VALUES
    (@dc_16, 'THUE_NGOAI', NULL, 'Đơn vị giao hàng mẫu', NULL, NULL, 'DEMO-VD016', '2026-12-13 10:00:00', '2026-12-13 12:00:00', NULL, 'CHUOI', 'DA_THANH_TOAN');

SET @vc_16 = (SELECT id FROM van_chuyen WHERE id_phieu_dieu_chuyen = @dc_16);
INSERT INTO chi_phi_van_chuyen
    (id_van_chuyen, loai_chi_phi, so_tien_du_kien, so_tien_thuc_te, ghi_chu, id_nguoi_ghi_nhan, thoi_gian_tao)
VALUES
    (@vc_16, 'CUOC_GIAO_HANG', 45000, 48000, 'Chi phí demo', @admin, '2026-12-13 16:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'XAC_NHAN_XUAT', 'phieu_dieu_chuyen', @dc_16, 'Đã bàn giao hàng và trừ tồn kho xuất.', '2026-12-13 10:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Hàng đang vận chuyển', 'DEMO-DC016: đã xuất hàng.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_16, '2026-12-13 10:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_b, 'XAC_NHAN_NHAN', 'phieu_dieu_chuyen', @dc_16, 'Kiểm nhận hàng tốt, hàng hỏng và lượng thiếu.', '2026-12-13 12:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_a, 'Đã kiểm nhận hàng', 'DEMO-DC016: đã có kết quả kiểm nhận.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_16, '2026-12-13 12:00:00');

INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@admin, 'CAP_NHAT_CHI_PHI', 'phieu_dieu_chuyen', @dc_16, 'Ghi nhận chi phí thực tế 48000 đồng.', '2026-12-13 16:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC016: DA_NHAN.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_16, '2026-12-13 12:00:00');


-- DEMO-DC017: CHO_DUYET | A -> B | Đề xuất bổ sung hàng cho B
INSERT INTO phieu_dieu_chuyen
    (ma_phieu, ma_yeu_cau, loai_phieu, ben_chiu_phi_de_xuat, id_chi_nhanh_xuat, id_chi_nhanh_nhan, id_nguoi_tao, id_nguoi_duyet, id_nguoi_xuat, id_nguoi_nhan, id_nguoi_huy, thoi_gian_huy, ly_do_tu_choi_huy, id_nguoi_xac_nhan_chiu_phi, thoi_gian_xac_nhan_chiu_phi, id_admin_xac_nhan_chi_phi, thoi_gian_admin_xac_nhan_chi_phi, trang_thai, ngay_mong_muon_nhan, muc_do_uu_tien, thoi_gian_tao, thoi_gian_duyet, thoi_gian_xuat, thoi_gian_nhan, thoi_gian_hoan_tat, ghi_chu)
VALUES
    ('DEMO-DC017', 'DC-REQ-017', 'CHUYEN_DI', 'BEN_XUAT', @cn_a, @cn_b, @ql_a, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'CHO_DUYET', '2026-12-15', 'BINH_THUONG', '2026-12-14 08:00:00', NULL, NULL, NULL, NULL, 'Đề xuất bổ sung hàng cho B');

SET @dc_17 = (SELECT id FROM phieu_dieu_chuyen WHERE ma_phieu = 'DEMO-DC017');
INSERT INTO lich_su_thao_tac
    (id_tai_khoan, loai_thao_tac, doi_tuong_tac_dong, id_doi_tuong, noi_dung_thay_doi, thoi_gian_tao)
VALUES
    (@ql_a, 'TAO_PHIEU', 'phieu_dieu_chuyen', @dc_17, 'Đề xuất bổ sung hàng cho B', '2026-12-14 08:00:00');

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@ql_b, 'Phiếu điều chuyển mới', 'DEMO-DC017: Đề xuất bổ sung hàng cho B', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_17, '2026-12-14 08:00:00');

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_17, @banh, 5, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO chi_tiet_dieu_chuyen
    (id_phieu_dieu_chuyen, id_san_pham, so_luong_yeu_cau, so_luong_duyet, ly_do_dieu_chinh_duyet, so_luong_xuat, so_luong_nhan, so_luong_hong, ghi_chu_kiem_nhan)
VALUES
    (@dc_17, @mily, 10, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO thong_bao
    (id_tai_khoan_nhan, tieu_de, noi_dung, loai_thong_bao, doi_tuong_lien_quan, id_doi_tuong_lien_quan, thoi_gian_tao)
VALUES
    (@admin, 'Cập nhật điều chuyển', 'DEMO-DC017: CHO_DUYET.', 'DIEU_CHUYEN', 'phieu_dieu_chuyen', @dc_17, '2026-12-14 08:00:00');

COMMIT;


SET @mbc_has_phien_ca = EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='phien_thu_ngan' AND COLUMN_NAME='id_ca_lam_viec'
);
SET @mbc_has_cc_ca = EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='cham_cong_ca' AND COLUMN_NAME='id_ca_lam_viec'
);
SELECT DATABASE() AS database_dang_dung,
       @mbc_has_phien_ca AS phien_co_id_ca_lam_viec,
       @mbc_has_cc_ca AS cham_cong_co_id_ca_lam_viec;

START TRANSACTION;

DROP TEMPORARY TABLE IF EXISTS mbc_lich, mbc_nv, mbc_nv_phu, mbc_cn, mbc_sp,
    mbc_ca, mbc_so, mbc_hd, mbc_ct, mbc_tong, mbc_hoa_don, mbc_diem, mbc_phien_tien, mbc_phien_ghi;

CREATE TEMPORARY TABLE mbc_lich (
    stt INT NOT NULL PRIMARY KEY,
    ngay DATE NOT NULL,
    slot INT NOT NULL,
    loai VARCHAR(20) NOT NULL,
    ten VARCHAR(100) NOT NULL,
    bat_dau DATETIME NOT NULL,
    ket_thuc DATETIME NOT NULL,
    so_don INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO mbc_lich (stt,ngay,slot,loai,ten,bat_dau,ket_thuc,so_don) VALUES
    (1,'2026-11-14',1,'SANG','Ca sáng [MBC261217]','2026-11-14 06:00:00','2026-11-14 14:00:00',10),
    (2,'2026-11-14',2,'CHIEU','Ca chiều [MBC261217]','2026-11-14 14:00:00','2026-11-14 18:00:00',12),
    (3,'2026-11-14',3,'TOI','Ca tối [MBC261217]','2026-11-14 18:00:00','2026-11-14 22:00:00',14),
    (4,'2026-11-15',1,'SANG','Ca sáng [MBC261217]','2026-11-15 06:00:00','2026-11-15 14:00:00',13),
    (5,'2026-11-15',2,'CHIEU','Ca chiều [MBC261217]','2026-11-15 14:00:00','2026-11-15 18:00:00',8),
    (6,'2026-11-15',3,'TOI','Ca tối [MBC261217]','2026-11-15 18:00:00','2026-11-15 22:00:00',10),
    (7,'2026-11-16',1,'SANG','Ca sáng [MBC261217]','2026-11-16 06:00:00','2026-11-16 14:00:00',6),
    (8,'2026-11-16',2,'CHIEU','Ca chiều [MBC261217]','2026-11-16 14:00:00','2026-11-16 18:00:00',8),
    (9,'2026-11-16',3,'TOI','Ca tối [MBC261217]','2026-11-16 18:00:00','2026-11-16 22:00:00',10),
    (10,'2026-11-17',1,'SANG','Ca sáng [MBC261217]','2026-11-17 06:00:00','2026-11-17 14:00:00',9),
    (11,'2026-11-17',2,'CHIEU','Ca chiều [MBC261217]','2026-11-17 14:00:00','2026-11-17 18:00:00',11),
    (12,'2026-11-17',3,'TOI','Ca tối [MBC261217]','2026-11-17 18:00:00','2026-11-17 22:00:00',6),
    (13,'2026-11-18',1,'SANG','Ca sáng [MBC261217]','2026-11-18 06:00:00','2026-11-18 14:00:00',5),
    (14,'2026-11-18',2,'CHIEU','Ca chiều [MBC261217]','2026-11-18 14:00:00','2026-11-18 18:00:00',7),
    (15,'2026-11-18',3,'TOI','Ca tối [MBC261217]','2026-11-18 18:00:00','2026-11-18 22:00:00',9),
    (16,'2026-11-19',1,'SANG','Ca sáng [MBC261217]','2026-11-19 06:00:00','2026-11-19 14:00:00',8),
    (17,'2026-11-19',2,'CHIEU','Ca chiều [MBC261217]','2026-11-19 14:00:00','2026-11-19 18:00:00',10),
    (18,'2026-11-19',3,'TOI','Ca tối [MBC261217]','2026-11-19 18:00:00','2026-11-19 22:00:00',5),
    (19,'2026-11-20',1,'SANG','Ca sáng [MBC261217]','2026-11-20 06:00:00','2026-11-20 14:00:00',11),
    (20,'2026-11-20',2,'CHIEU','Ca chiều [MBC261217]','2026-11-20 14:00:00','2026-11-20 18:00:00',6),
    (21,'2026-11-20',3,'TOI','Ca tối [MBC261217]','2026-11-20 18:00:00','2026-11-20 22:00:00',8),
    (22,'2026-11-21',1,'SANG','Ca sáng [MBC261217]','2026-11-21 06:00:00','2026-11-21 14:00:00',10),
    (23,'2026-11-21',2,'CHIEU','Ca chiều [MBC261217]','2026-11-21 14:00:00','2026-11-21 18:00:00',12),
    (24,'2026-11-21',3,'TOI','Ca tối [MBC261217]','2026-11-21 18:00:00','2026-11-21 22:00:00',14),
    (25,'2026-11-22',1,'SANG','Ca sáng [MBC261217]','2026-11-22 06:00:00','2026-11-22 14:00:00',13),
    (26,'2026-11-22',2,'CHIEU','Ca chiều [MBC261217]','2026-11-22 14:00:00','2026-11-22 18:00:00',8),
    (27,'2026-11-22',3,'TOI','Ca tối [MBC261217]','2026-11-22 18:00:00','2026-11-22 22:00:00',10),
    (28,'2026-11-23',1,'SANG','Ca sáng [MBC261217]','2026-11-23 06:00:00','2026-11-23 14:00:00',6),
    (29,'2026-11-23',2,'CHIEU','Ca chiều [MBC261217]','2026-11-23 14:00:00','2026-11-23 18:00:00',8),
    (30,'2026-11-23',3,'TOI','Ca tối [MBC261217]','2026-11-23 18:00:00','2026-11-23 22:00:00',10),
    (31,'2026-11-24',1,'SANG','Ca sáng [MBC261217]','2026-11-24 06:00:00','2026-11-24 14:00:00',9),
    (32,'2026-11-24',2,'CHIEU','Ca chiều [MBC261217]','2026-11-24 14:00:00','2026-11-24 18:00:00',11),
    (33,'2026-11-24',3,'TOI','Ca tối [MBC261217]','2026-11-24 18:00:00','2026-11-24 22:00:00',6),
    (34,'2026-11-25',1,'SANG','Ca sáng [MBC261217]','2026-11-25 06:00:00','2026-11-25 14:00:00',5),
    (35,'2026-11-25',2,'CHIEU','Ca chiều [MBC261217]','2026-11-25 14:00:00','2026-11-25 18:00:00',7),
    (36,'2026-11-25',3,'TOI','Ca tối [MBC261217]','2026-11-25 18:00:00','2026-11-25 22:00:00',9),
    (37,'2026-11-26',1,'SANG','Ca sáng [MBC261217]','2026-11-26 06:00:00','2026-11-26 14:00:00',8),
    (38,'2026-11-26',2,'CHIEU','Ca chiều [MBC261217]','2026-11-26 14:00:00','2026-11-26 18:00:00',10),
    (39,'2026-11-26',3,'TOI','Ca tối [MBC261217]','2026-11-26 18:00:00','2026-11-26 22:00:00',5),
    (40,'2026-11-27',1,'SANG','Ca sáng [MBC261217]','2026-11-27 06:00:00','2026-11-27 14:00:00',11),
    (41,'2026-11-27',2,'CHIEU','Ca chiều [MBC261217]','2026-11-27 14:00:00','2026-11-27 18:00:00',6),
    (42,'2026-11-27',3,'TOI','Ca tối [MBC261217]','2026-11-27 18:00:00','2026-11-27 22:00:00',8),
    (43,'2026-11-28',1,'SANG','Ca sáng [MBC261217]','2026-11-28 06:00:00','2026-11-28 14:00:00',10),
    (44,'2026-11-28',2,'CHIEU','Ca chiều [MBC261217]','2026-11-28 14:00:00','2026-11-28 18:00:00',12),
    (45,'2026-11-28',3,'TOI','Ca tối [MBC261217]','2026-11-28 18:00:00','2026-11-28 22:00:00',14),
    (46,'2026-11-29',1,'SANG','Ca sáng [MBC261217]','2026-11-29 06:00:00','2026-11-29 14:00:00',13),
    (47,'2026-11-29',2,'CHIEU','Ca chiều [MBC261217]','2026-11-29 14:00:00','2026-11-29 18:00:00',8),
    (48,'2026-11-29',3,'TOI','Ca tối [MBC261217]','2026-11-29 18:00:00','2026-11-29 22:00:00',10),
    (49,'2026-11-30',1,'SANG','Ca sáng [MBC261217]','2026-11-30 06:00:00','2026-11-30 14:00:00',6),
    (50,'2026-11-30',2,'CHIEU','Ca chiều [MBC261217]','2026-11-30 14:00:00','2026-11-30 18:00:00',8),
    (51,'2026-11-30',3,'TOI','Ca tối [MBC261217]','2026-11-30 18:00:00','2026-11-30 22:00:00',10),
    (52,'2026-12-01',1,'SANG','Ca sáng [MBC261217]','2026-12-01 06:00:00','2026-12-01 14:00:00',9),
    (53,'2026-12-01',2,'CHIEU','Ca chiều [MBC261217]','2026-12-01 14:00:00','2026-12-01 18:00:00',11),
    (54,'2026-12-01',3,'TOI','Ca tối [MBC261217]','2026-12-01 18:00:00','2026-12-01 22:00:00',6),
    (55,'2026-12-02',1,'SANG','Ca sáng [MBC261217]','2026-12-02 06:00:00','2026-12-02 14:00:00',5),
    (56,'2026-12-02',2,'CHIEU','Ca chiều [MBC261217]','2026-12-02 14:00:00','2026-12-02 18:00:00',7),
    (57,'2026-12-02',3,'TOI','Ca tối [MBC261217]','2026-12-02 18:00:00','2026-12-02 22:00:00',9),
    (58,'2026-12-03',1,'SANG','Ca sáng [MBC261217]','2026-12-03 06:00:00','2026-12-03 14:00:00',8),
    (59,'2026-12-03',2,'CHIEU','Ca chiều [MBC261217]','2026-12-03 14:00:00','2026-12-03 18:00:00',10),
    (60,'2026-12-03',3,'TOI','Ca tối [MBC261217]','2026-12-03 18:00:00','2026-12-03 22:00:00',5),
    (61,'2026-12-04',1,'SANG','Ca sáng [MBC261217]','2026-12-04 06:00:00','2026-12-04 14:00:00',11),
    (62,'2026-12-04',2,'CHIEU','Ca chiều [MBC261217]','2026-12-04 14:00:00','2026-12-04 18:00:00',6),
    (63,'2026-12-04',3,'TOI','Ca tối [MBC261217]','2026-12-04 18:00:00','2026-12-04 22:00:00',8),
    (64,'2026-12-05',1,'SANG','Ca sáng [MBC261217]','2026-12-05 06:00:00','2026-12-05 14:00:00',10),
    (65,'2026-12-05',2,'CHIEU','Ca chiều [MBC261217]','2026-12-05 14:00:00','2026-12-05 18:00:00',12),
    (66,'2026-12-05',3,'TOI','Ca tối [MBC261217]','2026-12-05 18:00:00','2026-12-05 22:00:00',14),
    (67,'2026-12-06',1,'SANG','Ca sáng [MBC261217]','2026-12-06 06:00:00','2026-12-06 14:00:00',13),
    (68,'2026-12-06',2,'CHIEU','Ca chiều [MBC261217]','2026-12-06 14:00:00','2026-12-06 18:00:00',8),
    (69,'2026-12-06',3,'TOI','Ca tối [MBC261217]','2026-12-06 18:00:00','2026-12-06 22:00:00',10),
    (70,'2026-12-07',1,'SANG','Ca sáng [MBC261217]','2026-12-07 06:00:00','2026-12-07 14:00:00',6),
    (71,'2026-12-07',2,'CHIEU','Ca chiều [MBC261217]','2026-12-07 14:00:00','2026-12-07 18:00:00',8),
    (72,'2026-12-07',3,'TOI','Ca tối [MBC261217]','2026-12-07 18:00:00','2026-12-07 22:00:00',10),
    (73,'2026-12-08',1,'SANG','Ca sáng [MBC261217]','2026-12-08 06:00:00','2026-12-08 14:00:00',9),
    (74,'2026-12-08',2,'CHIEU','Ca chiều [MBC261217]','2026-12-08 14:00:00','2026-12-08 18:00:00',11),
    (75,'2026-12-08',3,'TOI','Ca tối [MBC261217]','2026-12-08 18:00:00','2026-12-08 22:00:00',6),
    (76,'2026-12-09',1,'SANG','Ca sáng [MBC261217]','2026-12-09 06:00:00','2026-12-09 14:00:00',5),
    (77,'2026-12-09',2,'CHIEU','Ca chiều [MBC261217]','2026-12-09 14:00:00','2026-12-09 18:00:00',7),
    (78,'2026-12-09',3,'TOI','Ca tối [MBC261217]','2026-12-09 18:00:00','2026-12-09 22:00:00',9),
    (79,'2026-12-10',1,'SANG','Ca sáng [MBC261217]','2026-12-10 06:00:00','2026-12-10 14:00:00',8),
    (80,'2026-12-10',2,'CHIEU','Ca chiều [MBC261217]','2026-12-10 14:00:00','2026-12-10 18:00:00',10),
    (81,'2026-12-10',3,'TOI','Ca tối [MBC261217]','2026-12-10 18:00:00','2026-12-10 22:00:00',5),
    (82,'2026-12-11',1,'SANG','Ca sáng [MBC261217]','2026-12-11 06:00:00','2026-12-11 14:00:00',11),
    (83,'2026-12-11',2,'CHIEU','Ca chiều [MBC261217]','2026-12-11 14:00:00','2026-12-11 18:00:00',6),
    (84,'2026-12-11',3,'TOI','Ca tối [MBC261217]','2026-12-11 18:00:00','2026-12-11 22:00:00',8),
    (85,'2026-12-12',1,'SANG','Ca sáng [MBC261217]','2026-12-12 06:00:00','2026-12-12 14:00:00',10),
    (86,'2026-12-12',2,'CHIEU','Ca chiều [MBC261217]','2026-12-12 14:00:00','2026-12-12 18:00:00',12),
    (87,'2026-12-12',3,'TOI','Ca tối [MBC261217]','2026-12-12 18:00:00','2026-12-12 22:00:00',14),
    (88,'2026-12-13',1,'SANG','Ca sáng [MBC261217]','2026-12-13 06:00:00','2026-12-13 14:00:00',13),
    (89,'2026-12-13',2,'CHIEU','Ca chiều [MBC261217]','2026-12-13 14:00:00','2026-12-13 18:00:00',8),
    (90,'2026-12-13',3,'TOI','Ca tối [MBC261217]','2026-12-13 18:00:00','2026-12-13 22:00:00',10),
    (91,'2026-12-14',1,'SANG','Ca sáng [MBC261217]','2026-12-14 06:00:00','2026-12-14 14:00:00',6),
    (92,'2026-12-14',2,'CHIEU','Ca chiều [MBC261217]','2026-12-14 14:00:00','2026-12-14 18:00:00',8),
    (93,'2026-12-14',3,'TOI','Ca tối [MBC261217]','2026-12-14 18:00:00','2026-12-14 22:00:00',10),
    (94,'2026-12-15',1,'SANG','Ca sáng [MBC261217]','2026-12-15 06:00:00','2026-12-15 14:00:00',9),
    (95,'2026-12-15',2,'CHIEU','Ca chiều [MBC261217]','2026-12-15 14:00:00','2026-12-15 18:00:00',11),
    (96,'2026-12-15',3,'TOI','Ca tối [MBC261217]','2026-12-15 18:00:00','2026-12-15 22:00:00',6),
    (97,'2026-12-16',1,'SANG','Ca sáng [MBC261217]','2026-12-16 06:00:00','2026-12-16 14:00:00',5),
    (98,'2026-12-16',2,'CHIEU','Ca chiều [MBC261217]','2026-12-16 14:00:00','2026-12-16 18:00:00',7),
    (99,'2026-12-16',3,'TOI','Ca tối [MBC261217]','2026-12-16 18:00:00','2026-12-16 22:00:00',9),
    (100,'2026-12-17',4,'TU_DO','Ca tự do [MBC261217]','2026-12-17 04:30:00','2026-12-17 05:30:00',4);

-- Dùng ID thực tế, tên đăng nhập và sản phẩm đang tồn tại; không gán ID cứng.
CREATE TEMPORARY TABLE mbc_nv ENGINE=InnoDB AS
SELECT tk.id AS id_nv, tk.id_chi_nhanh,
       ROW_NUMBER() OVER(PARTITION BY tk.id_chi_nhanh ORDER BY tk.id) AS thu_tu,
       COUNT(*) OVER(PARTITION BY tk.id_chi_nhanh) AS so_nv
FROM tai_khoan tk
JOIN vai_tro vt ON vt.id=tk.id_vai_tro
JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh
WHERE vt.ma_vai_tro='CASHIER' AND vt.trang_thai='DANG_DUNG'
  AND tk.trang_thai='HOAT_DONG' AND cn.trang_thai='HOAT_DONG'
  AND cn.ma_chi_nhanh IN ('DEMO-a','DEMO-b');

CREATE TEMPORARY TABLE mbc_nv_phu ENGINE=InnoDB AS SELECT * FROM mbc_nv;

CREATE TEMPORARY TABLE mbc_cn ENGINE=InnoDB AS
SELECT cn.id AS id_cn, MIN(tk.id) AS id_ql
FROM chi_nhanh cn
JOIN tai_khoan tk ON tk.id_chi_nhanh=cn.id
JOIN vai_tro vt ON vt.id=tk.id_vai_tro
WHERE cn.ma_chi_nhanh IN ('DEMO-a','DEMO-b') AND cn.trang_thai='HOAT_DONG'
  AND tk.trang_thai='HOAT_DONG' AND vt.ma_vai_tro='MANAGER' AND vt.trang_thai='DANG_DUNG'
GROUP BY cn.id;

CREATE TEMPORARY TABLE mbc_sp ENGINE=InnoDB AS
SELECT k.id AS id_kho, k.id_chi_nhanh AS id_cn, sp.id AS id_sp, sp.gia_ban AS gia,
       ROW_NUMBER() OVER(PARTITION BY k.id_chi_nhanh ORDER BY sp.id) AS thu_tu,
       COUNT(*) OVER(PARTITION BY k.id_chi_nhanh) AS so_sp
FROM ton_kho k JOIN san_pham sp ON sp.id=k.id_san_pham
JOIN mbc_cn c ON c.id_cn=k.id_chi_nhanh
WHERE sp.trang_thai='DANG_DUNG' AND sp.gia_ban>0
  AND sp.ma_san_pham IN ('DEMO-NUOC','DEMO-TRA','DEMO-BANH','DEMO-MI','DEMO-MILY');

-- Không chồng giờ với ca có sẵn, không sửa các phiên đã được sử dụng.
CREATE TEMPORARY TABLE mbc_ca ENGINE=InnoDB AS
SELECT l.*, c.id_cn,c.id_ql, a.id_nv AS id_chinh,
       CASE WHEN a.so_nv>1 THEN b.id_nv ELSE NULL END AS id_phu,
       CAST(NULL AS UNSIGNED) AS id_ca,
       CAST(NULL AS UNSIGNED) AS id_pc,
       CAST(NULL AS UNSIGNED) AS id_phien
FROM mbc_lich l
CROSS JOIN mbc_cn c
JOIN mbc_nv a ON a.id_chi_nhanh=c.id_cn AND a.thu_tu=MOD(l.stt+c.id_cn,a.so_nv)+1
LEFT JOIN mbc_nv_phu b ON b.id_chi_nhanh=c.id_cn AND b.thu_tu=MOD(a.thu_tu,a.so_nv)+1
WHERE EXISTS (SELECT 1 FROM mbc_sp sp WHERE sp.id_cn=c.id_cn)
AND NOT EXISTS (
    SELECT 1 FROM ca_lam_viec ca
    WHERE ca.id_chi_nhanh=c.id_cn
      AND ca.gio_bat_dau < l.ket_thuc AND ca.gio_ket_thuc > l.bat_dau
)
AND NOT EXISTS (
    SELECT 1 FROM phien_thu_ngan p JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
    JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec
    WHERE ca.id_chi_nhanh=c.id_cn AND p.thoi_gian_mo < l.ket_thuc
      AND COALESCE(p.thoi_gian_dong, '9999-12-31 23:59:59') > l.bat_dau
)
AND NOT EXISTS (
    SELECT 1 FROM hoa_don h
    WHERE h.so_hoa_don COLLATE utf8mb4_unicode_ci=CONCAT('MBC261217-',c.id_cn,'-',DATE_FORMAT(l.ngay,'%Y%m%d'),'-',l.slot,'-01')
);

-- 1..14 hóa đơn cho mỗi ca; dao động theo ngày và cuối tuần.
CREATE TEMPORARY TABLE mbc_so (n INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO mbc_so VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14);

CREATE TEMPORARY TABLE mbc_hd ENGINE=InnoDB AS
SELECT c.stt,c.id_cn,n.n AS thu_tu,
       CONCAT('MBC261217-',c.id_cn,'-',DATE_FORMAT(c.ngay,'%Y%m%d'),'-',c.slot,'-',LPAD(n.n,2,'0')) AS so_hd,
       CASE WHEN c.id_phu IS NOT NULL AND MOD(n.n,3)=0 THEN c.id_phu ELSE c.id_chinh END AS id_tn,
       CASE WHEN MOD(c.stt+n.n+c.id_cn,10)<3 THEN 'QR' ELSE 'TIEN_MAT' END AS phuong_thuc,
       TIMESTAMPADD(MINUTE,FLOOR(n.n*TIMESTAMPDIFF(MINUTE,c.bat_dau,c.ket_thuc)/(c.so_don+1)),c.bat_dau) AS tao_luc,
       CAST(NULL AS UNSIGNED) AS id_kh,
       CAST(NULL AS UNSIGNED) AS id_cs,
       CAST(NULL AS UNSIGNED) AS id_hd
FROM mbc_ca c JOIN mbc_so n ON n.n<=c.so_don;

-- Một số hóa đơn gắn khách hàng demo, nếu khách đã đăng ký vào thời điểm bán.
-- Không gán cho khách hàng thật. Điểm chỉ cộng nếu có chính sách áp dụng.
UPDATE mbc_hd h
JOIN khach_hang k ON k.so_dien_thoai=CONCAT('000000000',1+MOD(h.stt+h.thu_tu,3))
    AND k.trang_thai='HOAT_DONG' AND k.ngay_dang_ky<=h.tao_luc
SET h.id_kh=k.id
WHERE MOD(h.stt+h.thu_tu,4)=0;

UPDATE mbc_hd h
SET h.id_cs=(
    SELECT cs.id FROM chinh_sach_tich_diem cs
    WHERE cs.thoi_gian_bat_dau<=h.tao_luc
      AND (cs.thoi_gian_ket_thuc IS NULL OR cs.thoi_gian_ket_thuc>=h.tao_luc)
      AND cs.trang_thai='HIEU_LUC' AND cs.so_tien_quy_doi>0 AND cs.so_diem_nhan>0
    ORDER BY cs.thoi_gian_bat_dau DESC,cs.id DESC LIMIT 1
)
WHERE h.id_kh IS NOT NULL;

-- 1-3 mặt hàng riêng biệt mỗi hóa đơn, số lượng 1-4, giá có tại danh mục.
CREATE TEMPORARY TABLE mbc_ct ENGINE=InnoDB AS
SELECT h.so_hd,h.stt,h.id_cn,h.id_tn,h.tao_luc,
       sp.id_sp,sp.id_kho,sp.gia,
       1+MOD(h.stt+h.thu_tu*3+sp.thu_tu+h.id_cn,4) AS sl
FROM mbc_hd h
JOIN mbc_sp sp ON sp.id_cn=h.id_cn
WHERE MOD(sp.thu_tu-1+sp.so_sp-MOD(h.stt+h.thu_tu+h.id_cn,sp.so_sp),sp.so_sp)
    < LEAST(sp.so_sp,1+MOD(h.stt+h.thu_tu,3));

CREATE TEMPORARY TABLE mbc_tong ENGINE=InnoDB AS
SELECT so_hd,SUM(sl*gia) AS tong FROM mbc_ct GROUP BY so_hd;

CREATE TEMPORARY TABLE mbc_phien_tien ENGINE=InnoDB AS
SELECT h.id_cn,h.stt,
       SUM(CASE WHEN h.phuong_thuc='TIEN_MAT' THEN t.tong ELSE 0 END) AS tien_mat
FROM mbc_hd h JOIN mbc_tong t ON t.so_hd COLLATE utf8mb4_unicode_ci=h.so_hd COLLATE utf8mb4_unicode_ci
GROUP BY h.id_cn,h.stt;

-- Tạo mỗi ca một phiên duy nhất, một thu ngân chính, một hỗ trợ nếu có.
INSERT INTO ca_lam_viec(id_chi_nhanh,ngay_lam_viec,loai_ca,ten_ca,gio_bat_dau,gio_ket_thuc,trang_thai)
SELECT id_cn,ngay,loai,ten,bat_dau,ket_thuc,'KET_THUC' FROM mbc_ca;

UPDATE mbc_ca c JOIN ca_lam_viec ca
ON ca.id_chi_nhanh=c.id_cn AND ca.ngay_lam_viec=c.ngay
AND ca.ten_ca=c.ten AND ca.gio_bat_dau=c.bat_dau AND ca.gio_ket_thuc=c.ket_thuc
SET c.id_ca=ca.id;

INSERT INTO phan_cong_ca(id_ca_lam_viec,id_tai_khoan,nhiem_vu,la_thu_ngan_chinh,ghi_chu)
SELECT id_ca,id_chinh,'THU_NGAN',1,'Dữ liệu mẫu báo cáo MBC261217' FROM mbc_ca;

INSERT INTO phan_cong_ca(id_ca_lam_viec,id_tai_khoan,nhiem_vu,la_thu_ngan_chinh,ghi_chu)
SELECT id_ca,id_phu,'THU_NGAN',0,'Dữ liệu mẫu hỗ trợ MBC261217' FROM mbc_ca WHERE id_phu IS NOT NULL;

UPDATE mbc_ca c JOIN phan_cong_ca pc
ON pc.id_ca_lam_viec=c.id_ca AND pc.id_tai_khoan=c.id_chinh
SET c.id_pc=pc.id;

-- Một số ca chờ đối soát; các ca còn lại đã đối soát.
-- Có mẫu khớp, thiếu 2.000 và thừa 5.000; đúng công thức tiền đầu ca + tiền mặt.
-- Tính đầy đủ số tiền và trạng thái trước, sau đó chèn theo cấu trúc thật.
CREATE TEMPORARY TABLE mbc_phien_ghi ENGINE=InnoDB AS
SELECT c.id_pc AS id_pc,c.id_ca AS id_ca,c.bat_dau AS mo,c.ket_thuc AS dong,
       200000+MOD(c.stt+c.id_cn,2)*100000 AS dau_ca,
       200000+MOD(c.stt+c.id_cn,2)*100000+t.tien_mat AS du_kien,
       200000+MOD(c.stt+c.id_cn,2)*100000+t.tien_mat+
           CASE WHEN MOD(c.stt+c.id_cn,11)=0 THEN -2000 WHEN MOD(c.stt+c.id_cn,17)=0 THEN 5000 ELSE 0 END AS thuc_te,
       CASE WHEN MOD(c.stt+c.id_cn,11)=0 THEN -2000 WHEN MOD(c.stt+c.id_cn,17)=0 THEN 5000 ELSE 0 END AS chenh_lech,
       CASE WHEN c.ngay>='2026-12-15' AND MOD(c.stt+c.id_cn,3)=0 THEN 'CHO_DOI_SOAT' ELSE 'DA_DOI_SOAT' END AS trang_thai,
       CASE WHEN c.ngay>='2026-12-15' AND MOD(c.stt+c.id_cn,3)=0 THEN NULL ELSE c.id_ql END AS id_ql,
       CASE WHEN c.ngay>='2026-12-15' AND MOD(c.stt+c.id_cn,3)=0 THEN NULL ELSE TIMESTAMPADD(MINUTE,5,c.ket_thuc) END AS doi_soat_luc
FROM mbc_ca c JOIN mbc_phien_tien t ON t.stt=c.stt AND t.id_cn=c.id_cn;

-- Schema đang chạy cũ: không tham chiếu cột id_ca_lam_viec của phiên.
-- Schema trong file V1 gửi: có cột bắt buộc này, nên vẫn ghi đầy đủ.
SET @mbc_sql = CONCAT(
    'INSERT INTO phien_thu_ngan (id_phan_cong_ca,',
    IF(@mbc_has_phien_ca,'id_ca_lam_viec,',''),
    'thoi_gian_mo,thoi_gian_dong,tien_dau_ca,tien_du_kien_cuoi_ca,tien_thuc_te,tien_chenh_lech,trang_thai,id_nguoi_doi_soat,thoi_gian_doi_soat) ',
    'SELECT id_pc,',
    IF(@mbc_has_phien_ca,'id_ca,',''),
    'mo,dong,dau_ca,du_kien,thuc_te,chenh_lech,trang_thai,id_ql,doi_soat_luc FROM mbc_phien_ghi'
);
PREPARE mbc_stmt FROM @mbc_sql;
EXECUTE mbc_stmt;
DEALLOCATE PREPARE mbc_stmt;

-- Cả hai schema: phiên liên kết qua id_phan_cong_ca của thu ngân chính.
UPDATE mbc_ca c JOIN phien_thu_ngan p ON p.id_phan_cong_ca=c.id_pc
SET c.id_phien=p.id;

-- Chấm công cũng tự kiểm tra xem có cột id_ca_lam_viec bắt buộc hay không.
SET @mbc_sql = CONCAT(
    'INSERT INTO cham_cong_ca(id_phan_cong_ca,',
    IF(@mbc_has_cc_ca,'id_ca_lam_viec,',''),
    'id_phien_thu_ngan,thoi_gian_vao,thoi_gian_ra) SELECT pc.id,',
    IF(@mbc_has_cc_ca,'c.id_ca,',''),
    'c.id_phien,c.bat_dau,c.ket_thuc FROM mbc_ca c JOIN phan_cong_ca pc ON pc.id_ca_lam_viec=c.id_ca'
);
PREPARE mbc_stmt FROM @mbc_sql;
EXECUTE mbc_stmt;
DEALLOCATE PREPARE mbc_stmt;

-- Hóa đơn liên kết đúng phiên dùng chung và người trực tiếp lập.
INSERT INTO hoa_don
    (so_hoa_don,id_phien_thu_ngan,id_thu_ngan,id_khach_hang,id_chuong_trinh_khuyen_mai,
     tong_tien_hang,tong_giam_gia,tien_phai_thanh_toan,trang_thai,ma_yeu_cau,thoi_gian_tao,thoi_gian_hoan_tat)
SELECT h.so_hd,c.id_phien,h.id_tn,h.id_kh,NULL,t.tong,0,t.tong,
       'DA_THANH_TOAN',CONCAT('REQ-',h.so_hd),h.tao_luc,TIMESTAMPADD(SECOND,30,h.tao_luc)
FROM mbc_hd h JOIN mbc_ca c ON c.id_cn=h.id_cn AND c.stt=h.stt
JOIN mbc_tong t ON t.so_hd COLLATE utf8mb4_unicode_ci=h.so_hd COLLATE utf8mb4_unicode_ci;

UPDATE mbc_hd h JOIN hoa_don hd ON hd.so_hoa_don COLLATE utf8mb4_unicode_ci = h.so_hd COLLATE utf8mb4_unicode_ci SET h.id_hd=hd.id;

INSERT INTO chi_tiet_hoa_don(id_hoa_don,id_san_pham,so_luong,don_gia,thanh_tien)
SELECT h.id_hd,ct.id_sp,ct.sl,ct.gia,ct.sl*ct.gia
FROM mbc_ct ct JOIN mbc_hd h ON h.so_hd COLLATE utf8mb4_unicode_ci=ct.so_hd COLLATE utf8mb4_unicode_ci;

INSERT INTO thanh_toan(id_hoa_don,phuong_thuc,so_tien_thanh_toan,so_tien_khach_dua,
    so_tien_tra_lai,noi_dung_chuyen_khoan,trang_thai,id_nguoi_xac_nhan,thoi_gian_xac_nhan)
SELECT h.id_hd,h.phuong_thuc,t.tong,
       CASE WHEN h.phuong_thuc='TIEN_MAT' THEN CEIL(t.tong/10000)*10000 ELSE t.tong END,
       CASE WHEN h.phuong_thuc='TIEN_MAT' THEN CEIL(t.tong/10000)*10000-t.tong ELSE 0 END,
       CASE WHEN h.phuong_thuc='QR' THEN CONCAT('MAU ',h.so_hd) ELSE NULL END,
       'DA_XAC_NHAN',h.id_tn,TIMESTAMPADD(SECOND,30,h.tao_luc)
FROM mbc_hd h JOIN mbc_tong t ON t.so_hd COLLATE utf8mb4_unicode_ci=h.so_hd COLLATE utf8mb4_unicode_ci;

-- Cộng điểm mẫu cùng ledger, không động tới tài khoản khách thật.
CREATE TEMPORARY TABLE mbc_diem ENGINE=InnoDB AS
SELECT h.id_hd,h.id_kh,h.id_cs,TIMESTAMPADD(SECOND,30,h.tao_luc) AS tao_luc,
       FLOOR(t.tong/cs.so_tien_quy_doi)*cs.so_diem_nhan AS diem
FROM mbc_hd h JOIN mbc_tong t ON t.so_hd COLLATE utf8mb4_unicode_ci=h.so_hd COLLATE utf8mb4_unicode_ci
JOIN chinh_sach_tich_diem cs ON cs.id=h.id_cs
WHERE h.id_kh IS NOT NULL AND cs.so_tien_quy_doi>0 AND cs.so_diem_nhan>0;

INSERT INTO lich_su_tich_diem
    (id_khach_hang,id_hoa_don,id_chinh_sach_tich_diem,so_diem_cong,thoi_gian_tao,ghi_chu)
SELECT id_kh,id_hd,id_cs,diem,tao_luc,'Tích điểm hóa đơn mẫu MBC261217'
FROM mbc_diem WHERE diem>0;

UPDATE khach_hang k
JOIN (SELECT id_kh,SUM(diem) AS tong_diem FROM mbc_diem GROUP BY id_kh) d ON d.id_kh=k.id
SET k.diem_hien_co=k.diem_hien_co+d.tong_diem;

-- Ghi một lượt nhập bù mẫu trước các giao dịch của mỗi ca.
-- Tổng NHAP_KHO + BAN_HANG của khối bổ sung = 0 trên từng sản phẩm/chi nhánh.
INSERT INTO bien_dong_kho(id_ton_kho,loai_bien_dong,so_luong_thay_doi,ma_chung_tu,ly_do,id_nguoi_thuc_hien,thoi_gian_tao)
SELECT ct.id_kho,'NHAP_KHO',SUM(ct.sl),
       CONCAT('MBC-NK-',c.id_cn,'-',DATE_FORMAT(c.ngay,'%Y%m%d'),'-',c.slot),
       'Nhập bù giả lập cho dữ liệu mẫu báo cáo; không đổi tồn thực tế',c.id_ql,c.bat_dau
FROM mbc_ct ct JOIN mbc_ca c ON c.stt=ct.stt AND c.id_cn=ct.id_cn
GROUP BY ct.id_kho,c.id_cn,c.ngay,c.slot,c.id_ql,c.bat_dau;

INSERT INTO bien_dong_kho(id_ton_kho,loai_bien_dong,so_luong_thay_doi,ma_chung_tu,ly_do,id_nguoi_thuc_hien,thoi_gian_tao)
SELECT id_kho,'BAN_HANG',-sl,so_hd,'Bán hàng mẫu MBC261217',id_tn,TIMESTAMPADD(SECOND,30,tao_luc)
FROM mbc_ct;

-- Kết quả của lần chạy (0 nếu đã nhập hết hoặc không có chi nhánh/ca phù hợp).
SELECT COUNT(*) AS so_hoa_don_moi FROM mbc_hd;
SELECT COUNT(*) AS so_phien_moi FROM mbc_ca;
SELECT COALESCE(SUM(tong),0) AS doanh_so_mau_moi FROM mbc_tong;

-- Kiểm tra cuối: 4 cột kiểm tra dưới đây đều phải bằng 0.
SELECT COUNT(*) AS loi_lien_ket_phien
FROM mbc_ca c LEFT JOIN phien_thu_ngan p ON p.id=c.id_phien
WHERE p.id IS NULL OR p.id_phan_cong_ca<>c.id_pc;

SELECT COUNT(*) AS loi_tien_hoa_don
FROM mbc_hd m
LEFT JOIN hoa_don h ON h.id=m.id_hd
LEFT JOIN thanh_toan t ON t.id_hoa_don=h.id
LEFT JOIN (SELECT id_hoa_don,SUM(thanh_tien) AS tong FROM chi_tiet_hoa_don GROUP BY id_hoa_don) x ON x.id_hoa_don=h.id
WHERE h.id IS NULL OR t.id IS NULL OR x.tong IS NULL
    OR h.tong_tien_hang<>x.tong OR h.tien_phai_thanh_toan<>t.so_tien_thanh_toan;

SELECT COUNT(*) AS loi_kiem_dem_tien
FROM mbc_ca c JOIN phien_thu_ngan p ON p.id=c.id_phien
JOIN mbc_phien_tien t ON t.stt=c.stt AND t.id_cn=c.id_cn
WHERE p.tien_du_kien_cuoi_ca<>p.tien_dau_ca+t.tien_mat
    OR p.tien_thuc_te<>p.tien_du_kien_cuoi_ca+p.tien_chenh_lech;

SELECT COUNT(*) AS loi_cham_cong
FROM mbc_hd h JOIN mbc_ca c ON c.stt=h.stt AND c.id_cn=h.id_cn
LEFT JOIN phan_cong_ca pc ON pc.id_ca_lam_viec=c.id_ca AND pc.id_tai_khoan=h.id_tn
LEFT JOIN cham_cong_ca cc ON cc.id_phan_cong_ca=pc.id AND cc.id_phien_thu_ngan=c.id_phien
WHERE cc.id IS NULL OR cc.thoi_gian_vao>h.tao_luc
    OR cc.thoi_gian_ra IS NULL OR cc.thoi_gian_ra<TIMESTAMPADD(SECOND,30,h.tao_luc);

DROP TEMPORARY TABLE IF EXISTS mbc_lich,mbc_nv,mbc_nv_phu,mbc_cn,mbc_sp,
    mbc_ca,mbc_so,mbc_hd,mbc_ct,mbc_tong,mbc_hoa_don,mbc_diem,mbc_phien_tien,mbc_phien_ghi;
