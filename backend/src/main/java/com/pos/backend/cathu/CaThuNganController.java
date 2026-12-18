package com.pos.backend.cathu;

import java.math.BigDecimal;
import java.security.Principal;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.ResponseEntity;

@RestController
@RequestMapping("/api/thu-ngan")
public class CaThuNganController {

    private static final BigDecimal GIOI_HAN_TIEN =
            new BigDecimal("9999999999999999.99");

    private final JdbcTemplate jdbc;

    public CaThuNganController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public record MoPhienRequest(
            Long idPhanCongCa,
            BigDecimal tienDauCa, String maQr, String hanhDong
    ) {}

    public record DongPhienRequest(
            BigDecimal tienThucTe, String maQr, String hanhDong, Long idPhien
    ) {}

    public record PhanCongCaResponse(
            long idPhanCongCa,
            long idCaLamViec,
            String ngayLamViec,
            String loaiCa,
            String gioBatDau,
            String gioKetThuc,
            String tenChiNhanh,
            String trangThaiMo,
            boolean laThuNganChinh, String tenThuNganChinh, Long idPhien, String thoiGianVao, String thoiGianRa
    ) {}

    public record PhienResponse(
            long id,
            String ngayLamViec,
            String loaiCa,
            String tenChiNhanh,
            String tenThuNgan,
            String thoiGianMo,
            String thoiGianDong,
            BigDecimal tienDauCa,
            BigDecimal doanhThuTienMat,
            BigDecimal doanhThuQr,
            BigDecimal tienDuKienCuoiCa,
            BigDecimal tienThucTe,
            BigDecimal tienChenhLech,
            int soHoaDon,
            String trangThai
    ) {}

    public record GiaoDichResponse(
            String soHoaDon,
            long idNguoiBan,
            String tenNguoiBan,
            String thoiGian,
            String phuongThuc,
            BigDecimal soTien,
            String trangThai
    ) {}

    public record DoanhSoNhanVienResponse(long idNhanVien,String tenNhanVien,boolean laThuNganChinh,
            long soHoaDon,BigDecimal doanhThuTienMat,BigDecimal doanhThuQr,BigDecimal doanhThu) {}

    public record DoiSoatChiTiet(
            PhienResponse phien,
            List<GiaoDichResponse> giaoDich,
            List<DoanhSoNhanVienResponse> doanhSoNhanVien
    ) {}

    private record TaiKhoan(
            long id,
            Long idChiNhanh,
            String maVaiTro
    ) {}

    private record PhanCong(
            long id,
            long idCaLamViec,
            long idChiNhanh, boolean chinh
    ) {}

    private record PhienCoBan(
            long id,
            String ngayLamViec,
            String loaiCa,
            String tenChiNhanh,
            String tenThuNgan,
            String thoiGianMo,
            String thoiGianDong,
            BigDecimal tienDauCa,
            BigDecimal tienDuKienCuoiCa,
            BigDecimal tienThucTe,
            BigDecimal tienChenhLech,
            String trangThai
    ) {}

    private record ThongKe(
            BigDecimal doanhThuTienMat,
            BigDecimal doanhThuQr,
            int soHoaDon
    ) {}

    @GetMapping("/phan-cong-cua-toi")
    public List<PhanCongCaResponse> layPhanCongCuaToi(
            Principal principal
    ) {
        TaiKhoan tk = layTaiKhoan(principal.getName());
        kiemTraThuNgan(tk);

        if (tk.idChiNhanh() == null) return List.of();
        return jdbc.query("""
                SELECT pc.id AS id_phan_cong, ca.id AS id_ca,
                       DATE_FORMAT(ca.ngay_lam_viec, '%d/%m/%Y') AS ngay_lam_viec,
                       COALESCE(ca.ten_ca,ca.loai_ca) AS loai_ca,
                       DATE_FORMAT(ca.gio_bat_dau, '%H:%i') AS gio_bat_dau,
                       CONCAT(DATE_FORMAT(ca.gio_ket_thuc, '%H:%i'),
                         IF(DATE(ca.gio_ket_thuc)>ca.ngay_lam_viec,' (+1 ngày)','')) AS gio_ket_thuc,
                       cn.ten_chi_nhanh, pc.la_thu_ngan_chinh, tkc.ho_ten AS ten_chinh,
                       p.id AS id_phien,
                       DATE_FORMAT(cc.thoi_gian_vao,'%d/%m/%Y %H:%i:%s') AS tg_vao,
                       DATE_FORMAT(cc.thoi_gian_ra,'%d/%m/%Y %H:%i:%s') AS tg_ra,
                       CASE
                         WHEN p.id IS NOT NULL AND p.trang_thai<>'DANG_MO' THEN 'DA_DONG'
                         WHEN cc.thoi_gian_ra IS NOT NULL THEN 'DA_RA'
                         WHEN cc.id IS NOT NULL THEN 'DANG_LAM'
                         WHEN ca.trang_thai='KET_THUC' OR ca.gio_ket_thuc<=NOW() THEN 'HET_GIO'
                         WHEN ca.gio_bat_dau>DATE_ADD(NOW(),INTERVAL 15 MINUTE) THEN 'CHUA_DEN_GIO'
                         WHEN p.id IS NULL AND pc.la_thu_ngan_chinh=1 THEN 'CO_THE_MO'
                         WHEN p.id IS NULL THEN 'CHO_THU_NGAN_CHINH'
                         ELSE 'CO_THE_VAO'
                       END AS trang_thai_mo
                FROM phan_cong_ca pc
                JOIN ca_lam_viec ca ON ca.id=pc.id_ca_lam_viec
                JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
                LEFT JOIN phan_cong_ca pcc ON pcc.id_ca_lam_viec=ca.id AND pcc.la_thu_ngan_chinh=1
                LEFT JOIN tai_khoan tkc ON tkc.id=pcc.id_tai_khoan
                LEFT JOIN phien_thu_ngan p ON p.id=(
                    SELECT MAX(p2.id) FROM phien_thu_ngan p2
                    JOIN phan_cong_ca pc2 ON pc2.id=p2.id_phan_cong_ca
                    WHERE pc2.id_ca_lam_viec=ca.id
                )
                LEFT JOIN cham_cong_ca cc ON cc.id_phan_cong_ca=pc.id
                WHERE pc.id_tai_khoan=? AND pc.nhiem_vu='THU_NGAN'
                  AND ca.id_chi_nhanh=? AND cn.trang_thai='HOAT_DONG'
                  AND (ca.ngay_lam_viec=CURDATE() OR
                    (ca.gio_bat_dau<=DATE_ADD(NOW(),INTERVAL 15 MINUTE) AND ca.gio_ket_thuc>NOW()) OR (p.trang_thai='DANG_MO' AND cc.thoi_gian_ra IS NULL AND cc.id IS NOT NULL))
                ORDER BY ca.gio_bat_dau, pc.id
                """,(rs,i)->new PhanCongCaResponse(
                rs.getLong("id_phan_cong"),rs.getLong("id_ca"),
                rs.getString("ngay_lam_viec"),rs.getString("loai_ca"),
                rs.getString("gio_bat_dau"),rs.getString("gio_ket_thuc"),
                rs.getString("ten_chi_nhanh"),rs.getString("trang_thai_mo"),
                rs.getBoolean("la_thu_ngan_chinh"),rs.getString("ten_chinh"),rs.getObject("id_phien",Long.class),rs.getString("tg_vao"),rs.getString("tg_ra")
        ),tk.id(),tk.idChiNhanh());
    }


    @GetMapping("/phien/hien-tai")
    public ResponseEntity<PhienResponse> layPhienHienTai(Principal principal) {
        TaiKhoan tk = layTaiKhoan(principal.getName());
        kiemTraThuNgan(tk);

        Long idPhien = timPhienDangMo(tk.id(), false);

        if (idPhien == null) {
            return ResponseEntity.noContent().build();
        }

        return ResponseEntity.ok(docPhien(idPhien));
    }

    @PostMapping("/phien/mo")
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional(isolation = Isolation.READ_COMMITTED)
    public PhienResponse moPhien(
            @RequestBody MoPhienRequest request,
            Principal principal
    ) {
        if(request==null || request.idPhanCongCa()==null || request.idPhanCongCa()<=0)
            throw loiNhap("Thông tin phân công không hợp lệ.");
        TaiKhoan tk=khoaThuNganTheoChiNhanh(principal);
        kiemTraQr(tk,request.maQr());
        if(timPhienDangMo(tk.id(),true)!=null) throw loiTrung("Bạn đang trong một ca bán hàng.");
        PhanCong pc=docPhanCongTrongGio(request.idPhanCongCa(),tk);
        List<Long> ds=jdbc.query("""
                SELECT p.id FROM phien_thu_ngan p
                JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
                WHERE pc_phien.id_ca_lam_viec=?
                ORDER BY p.id FOR UPDATE
                """,
                (rs,i)->rs.getLong(1),pc.idCaLamViec());
        if(ds.size()>1) throw loiTrung("Ca có nhiều phiên cũ, cần cửa hàng trưởng kiểm tra.");
        Long idPhien;
        if("MO_PHIEN".equals(request.hanhDong())) {
            if(!pc.chinh()) throw loiCam("Chỉ thu ngân chính được mở phiên.");
            if(!ds.isEmpty()) throw loiTrung("Ca đã có phiên. Không được mở thêm hoặc mở lại.");
            if(!tienHopLe(request.tienDauCa())) throw loiNhap("Tiền đầu ca không hợp lệ.");
            // Schema mới có khóa ghép ca; schema cũ xác định ca qua phân công.
            if(coCotIdCa("phien_thu_ngan")) {
                jdbc.update("""
                        INSERT INTO phien_thu_ngan(id_phan_cong_ca,id_ca_lam_viec,thoi_gian_mo,tien_dau_ca,trang_thai)
                        VALUES(?,?,NOW(),?,'DANG_MO')
                        """,pc.id(),pc.idCaLamViec(),request.tienDauCa());
            } else {
                jdbc.update("""
                        INSERT INTO phien_thu_ngan(id_phan_cong_ca,thoi_gian_mo,tien_dau_ca,trang_thai)
                        VALUES(?,NOW(),?,'DANG_MO')
                        """,pc.id(),request.tienDauCa());
            }
            idPhien=jdbc.queryForObject("SELECT LAST_INSERT_ID()",Long.class);
            jdbc.update("UPDATE ca_lam_viec SET trang_thai='DANG_DIEN_RA' WHERE id=?",pc.idCaLamViec());
        } else if("VAO_CA".equals(request.hanhDong())) {
            if(pc.chinh()) throw loiCam("Thu ngân chính phải thực hiện mở phiên.");
            if(ds.isEmpty()) throw loiTrung("Chờ thu ngân chính mở phiên.");
            idPhien=ds.get(0);
            String tt=jdbc.queryForObject("SELECT trang_thai FROM phien_thu_ngan WHERE id=?",String.class,idPhien);
            if(!"DANG_MO".equals(tt)) throw loiTrung("Phiên đã đóng. Không thể vào ca.");
        } else throw loiNhap("Hành động không hợp lệ.");
        Integer n=jdbc.queryForObject("SELECT COUNT(*) FROM cham_cong_ca WHERE id_phan_cong_ca=?",Integer.class,pc.id());
        if(n!=null && n>0) throw loiTrung("Bạn đã vào/ra ca này. Không thể vào lại.");
        if(coCotIdCa("cham_cong_ca")) {
            jdbc.update("""
                    INSERT INTO cham_cong_ca(id_phan_cong_ca,id_ca_lam_viec,id_phien_thu_ngan,thoi_gian_vao)
                    VALUES(?,?,?,NOW())
                    """,pc.id(),pc.idCaLamViec(),idPhien);
        } else {
            jdbc.update("""
                    INSERT INTO cham_cong_ca(id_phan_cong_ca,id_phien_thu_ngan,thoi_gian_vao)
                    VALUES(?,?,NOW())
                    """,pc.id(),idPhien);
        }
        return docPhien(idPhien);
    }

    // Chỉ dùng khi tạo bản ghi, để không bắt buộc thay đổi schema đang chạy.
    private boolean coCotIdCa(String bang) {
        Integer n=jdbc.queryForObject("""
                SELECT COUNT(*) FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=? AND COLUMN_NAME='id_ca_lam_viec'
                """,Integer.class,bang);
        return n!=null && n>0;
    }

    private void kiemTraQr(TaiKhoan tk,String qr) {
        String ma=jdbc.queryForObject("SELECT ma_qr_nhan_vien FROM tai_khoan WHERE id=?",String.class,tk.id());
        if(ma==null || qr==null || !ma.equals(qr.strip()))
            throw loiCam("QR không khớp với tài khoản đang đăng nhập hoặc chưa được cấp.");
    }

    // Cùng thứ tự khóa với QuanLyCaController: chi nhánh trước, sau đó tài khoản/phiên.
    private TaiKhoan khoaThuNganTheoChiNhanh(Principal principal) {
        TaiKhoan truoc=layTaiKhoan(principal.getName());
        kiemTraThuNgan(truoc);
        if(truoc.idChiNhanh()==null) throw loiCam("Tài khoản chưa được gán chi nhánh.");
        if(jdbc.query("SELECT id FROM chi_nhanh WHERE id=? AND trang_thai='HOAT_DONG' FOR UPDATE",
                (rs,i)->rs.getLong(1),truoc.idChiNhanh()).isEmpty())
            throw loiCam("Chi nhánh không hoạt động.");
        TaiKhoan tk=layTaiKhoanKhoa(principal.getName());
        kiemTraThuNgan(tk);
        if(!truoc.idChiNhanh().equals(tk.idChiNhanh())) throw loiTrung("Chi nhánh đã thay đổi. Hãy thực hiện lại.");
        return tk;
    }

    private PhanCong docPhanCongTrongGio(long id,TaiKhoan tk) {
        return jdbc.query("""
                SELECT pc.id,ca.id AS id_ca,ca.id_chi_nhanh,pc.la_thu_ngan_chinh
                FROM phan_cong_ca pc JOIN ca_lam_viec ca ON ca.id=pc.id_ca_lam_viec
                WHERE pc.id=? AND pc.id_tai_khoan=? AND pc.nhiem_vu='THU_NGAN'
                  AND ca.id_chi_nhanh=? AND ca.trang_thai IN ('DU_KIEN','DANG_DIEN_RA')
                  AND ca.gio_bat_dau<=DATE_ADD(NOW(),INTERVAL 15 MINUTE)
                  AND ca.gio_ket_thuc>NOW()
                FOR UPDATE
                """,(rs,i)->new PhanCong(rs.getLong("id"),rs.getLong("id_ca"),rs.getLong("id_chi_nhanh"),rs.getBoolean("la_thu_ngan_chinh")),
                id,tk.id(),tk.idChiNhanh()).stream().findFirst().orElseThrow(
                ()->loiCam("Không có phân công hợp lệ hoặc ngoài khung giờ mở phiên (sớm tối đa 15 phút)."));
    }

    @PostMapping("/phien/dong")
    @Transactional(isolation = Isolation.READ_COMMITTED)
    public PhienResponse dongPhien(@RequestBody DongPhienRequest request,Principal principal) {
        if(request==null || request.idPhien()==null) throw loiNhap("Thiếu thông tin phiên.");
        TaiKhoan tk=khoaThuNganTheoChiNhanh(principal);
        kiemTraQr(tk,request.maQr());
        Long idPhien=timPhienDangMo(tk.id(),true);
        if(idPhien==null || !idPhien.equals(request.idPhien())) throw loiTrung("Bạn không còn trong phiên này.");
        Boolean chinh=jdbc.queryForObject("""
                SELECT pc.la_thu_ngan_chinh FROM cham_cong_ca cc
                JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
                WHERE cc.id_phien_thu_ngan=? AND pc.id_tai_khoan=? AND cc.thoi_gian_ra IS NULL
                """,Boolean.class,idPhien,tk.id());
        if("RA_CA".equals(request.hanhDong())) {
            if(Boolean.TRUE.equals(chinh)) throw loiCam("Thu ngân chính phải đóng phiên.");
            jdbc.update("""
                    UPDATE cham_cong_ca cc JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
                    SET cc.thoi_gian_ra=NOW()
                    WHERE cc.id_phien_thu_ngan=? AND pc.id_tai_khoan=? AND cc.thoi_gian_ra IS NULL
                    """,idPhien,tk.id());
            return docPhien(idPhien);
        }
        if(!"DONG_PHIEN".equals(request.hanhDong())) throw loiNhap("Hành động không hợp lệ.");
        if(!Boolean.TRUE.equals(chinh)) throw loiCam("Chỉ thu ngân chính được đóng phiên.");
        if(!tienHopLe(request.tienThucTe())) throw loiNhap("Số tiền thực tế không hợp lệ.");
        Integer hoTro=jdbc.queryForObject("""
                SELECT COUNT(*) FROM cham_cong_ca cc JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
                WHERE cc.id_phien_thu_ngan=? AND cc.thoi_gian_ra IS NULL AND pc.la_thu_ngan_chinh=0
                """,Integer.class,idPhien);
        if(hoTro!=null && hoTro>0) throw loiTrung("Vẫn còn nhân viên hỗ trợ đang trong ca. Yêu cầu họ quét QR ra ca trước.");
        Integer giaoDichCho = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM hoa_don
                WHERE id_phien_thu_ngan = ?
                  AND trang_thai <> 'DA_THANH_TOAN'
                """, Integer.class, idPhien);

        if (giaoDichCho != null && giaoDichCho > 0) {
            throw loiTrung("Vẫn còn hóa đơn chưa thanh toán. Vui lòng xử lý trước khi đóng phiên.");
        }

        PhienResponse phien = docPhien(idPhien);

        BigDecimal tienDuKien = phien.tienDauCa()
                .add(phien.doanhThuTienMat());

        BigDecimal tienThucTe = request.tienThucTe();
        BigDecimal chenhLech = tienThucTe.subtract(tienDuKien);

        int soDong = jdbc.update("""
                UPDATE phien_thu_ngan
                SET thoi_gian_dong = NOW(),
                    tien_du_kien_cuoi_ca = ?,
                    tien_thuc_te = ?,
                    tien_chenh_lech = ?,
                    trang_thai = 'CHO_DOI_SOAT'
                WHERE id = ?
                  AND thoi_gian_dong IS NULL
                  AND trang_thai = 'DANG_MO'
                """, tienDuKien, tienThucTe, chenhLech, idPhien);

        if (soDong != 1) {
            throw loiTrung("Phiên thu ngân đã được đóng hoặc không còn hợp lệ.");
        }

        jdbc.update("UPDATE cham_cong_ca SET thoi_gian_ra=NOW() WHERE id_phien_thu_ngan=? AND thoi_gian_ra IS NULL",idPhien);
        jdbc.update("UPDATE ca_lam_viec c JOIN phan_cong_ca pc_phien ON pc_phien.id_ca_lam_viec=c.id JOIN phien_thu_ngan p ON p.id_phan_cong_ca=pc_phien.id SET c.trang_thai='KET_THUC' WHERE p.id=?",idPhien);
        return docPhien(idPhien);
    }

    @GetMapping("/doi-soat")
    public List<PhienResponse> layDanhSachDoiSoat(
            @RequestParam(name="trangThai",defaultValue="CHO_DOI_SOAT") String trangThai, Principal principal
    ) {
        TaiKhoan tk = layTaiKhoan(principal.getName());
        kiemTraQuanLy(tk);

        if(!"CHO_DOI_SOAT".equals(trangThai) && !"DA_DOI_SOAT".equals(trangThai))
            throw loiNhap("Trạng thái đối soát không hợp lệ.");
        String sql = """
                SELECT p.id
                FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id = p.id_phan_cong_ca
                JOIN ca_lam_viec ca ON ca.id = pc.id_ca_lam_viec
                WHERE p.trang_thai = ?
                """;

        List<Long> ids;

        if ("ADMIN".equals(tk.maVaiTro())) {
            ids = jdbc.query(
                    sql + " ORDER BY p.thoi_gian_dong DESC",
                    (rs, i) -> rs.getLong("id"),trangThai
            );
        } else {
            ids = jdbc.query(
                    sql + """
                             AND ca.id_chi_nhanh = ?
                             ORDER BY p.thoi_gian_dong DESC
                            """,
                    (rs, i) -> rs.getLong("id"),
                    trangThai,tk.idChiNhanh()
            );
        }

        return ids.stream().map(this::docPhien).toList();
    }

    @GetMapping("/doi-soat/{id}")
    public DoiSoatChiTiet xemChiTietDoiSoat(
            @PathVariable long id,
            Principal principal
    ) {
        TaiKhoan tk = layTaiKhoan(principal.getName());
        kiemTraQuanLy(tk);
        kiemTraChiNhanhPhien(id, tk);

        PhienResponse phien = docPhien(id);

        List<GiaoDichResponse> giaoDich = jdbc.query("""
                SELECT h.so_hoa_don, h.id_thu_ngan, nv.ho_ten AS ten_nguoi_ban,
                       DATE_FORMAT(h.thoi_gian_hoan_tat, '%d/%m/%Y %H:%i:%s') AS thoi_gian,
                       t.phuong_thuc,
                       t.so_tien_thanh_toan,
                       t.trang_thai
                FROM hoa_don h
                JOIN tai_khoan nv ON nv.id=h.id_thu_ngan
                LEFT JOIN thanh_toan t ON t.id_hoa_don = h.id
                WHERE h.id_phien_thu_ngan = ?
                ORDER BY h.id
                """, (rs, i) -> new GiaoDichResponse(
                rs.getString("so_hoa_don"),
                rs.getLong("id_thu_ngan"),
                rs.getString("ten_nguoi_ban"),
                rs.getString("thoi_gian"),
                rs.getString("phuong_thuc"),
                rs.getBigDecimal("so_tien_thanh_toan"),
                rs.getString("trang_thai")
        ), id);

        List<DoanhSoNhanVienResponse> doanhSo=jdbc.query("""
                SELECT pc.id_tai_khoan,nv.ho_ten,pc.la_thu_ngan_chinh,
                    COUNT(t.id) AS so_hoa_don,
                    COALESCE(SUM(CASE WHEN t.phuong_thuc='TIEN_MAT' THEN t.so_tien_thanh_toan ELSE 0 END),0) AS tien_mat,
                    COALESCE(SUM(CASE WHEN t.phuong_thuc='QR' THEN t.so_tien_thanh_toan ELSE 0 END),0) AS qr,
                    COALESCE(SUM(t.so_tien_thanh_toan),0) AS doanh_thu
                FROM phien_thu_ngan p
                JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
                JOIN phan_cong_ca pc ON pc.id_ca_lam_viec=pc_phien.id_ca_lam_viec AND pc.nhiem_vu='THU_NGAN'
                JOIN tai_khoan nv ON nv.id=pc.id_tai_khoan
                LEFT JOIN hoa_don h ON h.id_phien_thu_ngan=p.id AND h.id_thu_ngan=pc.id_tai_khoan
                    AND h.trang_thai='DA_THANH_TOAN'
                LEFT JOIN thanh_toan t ON t.id_hoa_don=h.id AND t.trang_thai='DA_XAC_NHAN'
                WHERE p.id=?
                GROUP BY pc.id_tai_khoan,nv.ho_ten,pc.la_thu_ngan_chinh
                ORDER BY pc.la_thu_ngan_chinh DESC,nv.ho_ten,pc.id_tai_khoan
                """,(rs,i)->new DoanhSoNhanVienResponse(rs.getLong("id_tai_khoan"),rs.getString("ho_ten"),
                    rs.getBoolean("la_thu_ngan_chinh"),rs.getLong("so_hoa_don"),
                    rs.getBigDecimal("tien_mat"),rs.getBigDecimal("qr"),rs.getBigDecimal("doanh_thu")),id);
        return new DoiSoatChiTiet(phien, giaoDich,doanhSo);
    }

    @PostMapping("/doi-soat/{id}")
    @Transactional
    public PhienResponse xacNhanDoiSoat(
            @PathVariable long id,
            Principal principal
    ) {
        TaiKhoan tk = layTaiKhoanKhoa(principal.getName());
        kiemTraQuanLy(tk);

        List<Long> phien = jdbc.query("""
                SELECT p.id
                FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id = p.id_phan_cong_ca
                JOIN ca_lam_viec ca ON ca.id = pc.id_ca_lam_viec
                WHERE p.id = ?
                  AND p.trang_thai = 'CHO_DOI_SOAT'
                FOR UPDATE
                """, (rs, i) -> rs.getLong("id"), id);

        if (phien.isEmpty()) {
            throw loiTrung("Phiên không tồn tại hoặc đã được đối soát.");
        }

        kiemTraChiNhanhPhien(id, tk);

        int soDong = jdbc.update("""
                UPDATE phien_thu_ngan
                SET trang_thai = 'DA_DOI_SOAT',
                    id_nguoi_doi_soat = ?,
                    thoi_gian_doi_soat = NOW()
                WHERE id = ?
                  AND trang_thai = 'CHO_DOI_SOAT'
                """, tk.id(), id);

        if (soDong != 1) {
            throw loiTrung("Không thể xác nhận đối soát phiên này.");
        }

        return docPhien(id);
    }

    private PhienResponse docPhien(long id) {
        PhienCoBan p = jdbc.query("""
                SELECT p.id,
                       DATE_FORMAT(ca.ngay_lam_viec, '%d/%m/%Y') AS ngay_lam_viec,
                       COALESCE(ca.ten_ca,ca.loai_ca) AS loai_ca,
                       cn.ten_chi_nhanh,
                       tk.ho_ten AS ten_thu_ngan,
                       DATE_FORMAT(p.thoi_gian_mo, '%d/%m/%Y %H:%i:%s') AS thoi_gian_mo,
                       DATE_FORMAT(p.thoi_gian_dong, '%d/%m/%Y %H:%i:%s') AS thoi_gian_dong,
                       p.tien_dau_ca,
                       p.tien_du_kien_cuoi_ca,
                       p.tien_thuc_te,
                       p.tien_chenh_lech,
                       p.trang_thai
                FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id = p.id_phan_cong_ca
                JOIN ca_lam_viec ca ON ca.id = pc.id_ca_lam_viec
                JOIN chi_nhanh cn ON cn.id = ca.id_chi_nhanh
                JOIN tai_khoan tk ON tk.id = pc.id_tai_khoan
                WHERE p.id = ?
                """, (rs, i) -> new PhienCoBan(
                rs.getLong("id"),
                rs.getString("ngay_lam_viec"),
                rs.getString("loai_ca"),
                rs.getString("ten_chi_nhanh"),
                rs.getString("ten_thu_ngan"),
                rs.getString("thoi_gian_mo"),
                rs.getString("thoi_gian_dong"),
                rs.getBigDecimal("tien_dau_ca"),
                rs.getBigDecimal("tien_du_kien_cuoi_ca"),
                rs.getBigDecimal("tien_thuc_te"),
                rs.getBigDecimal("tien_chenh_lech"),
                rs.getString("trang_thai")
        ), id).stream().findFirst().orElseThrow(
                () -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Không tìm thấy phiên thu ngân."
                )
        );

        ThongKe tk = jdbc.queryForObject("""
                SELECT
                    COALESCE(SUM(
                        CASE WHEN t.phuong_thuc = 'TIEN_MAT'
                        THEN t.so_tien_thanh_toan ELSE 0 END
                    ), 0) AS doanh_thu_tien_mat,
                    COALESCE(SUM(
                        CASE WHEN t.phuong_thuc = 'QR'
                        THEN t.so_tien_thanh_toan ELSE 0 END
                    ), 0) AS doanh_thu_qr,
                    COUNT(DISTINCT h.id) AS so_hoa_don
                FROM hoa_don h
                JOIN thanh_toan t ON t.id_hoa_don = h.id
                WHERE h.id_phien_thu_ngan = ?
                  AND h.trang_thai = 'DA_THANH_TOAN'
                  AND t.trang_thai = 'DA_XAC_NHAN'
                """, (rs, i) -> new ThongKe(
                rs.getBigDecimal("doanh_thu_tien_mat"),
                rs.getBigDecimal("doanh_thu_qr"),
                rs.getInt("so_hoa_don")
        ), id);

        BigDecimal tienDuKien = p.tienDuKienCuoiCa() != null
                ? p.tienDuKienCuoiCa()
                : p.tienDauCa().add(tk.doanhThuTienMat());

        return new PhienResponse(
                p.id(),
                p.ngayLamViec(),
                p.loaiCa(),
                p.tenChiNhanh(),
                p.tenThuNgan(),
                p.thoiGianMo(),
                p.thoiGianDong(),
                p.tienDauCa(),
                tk.doanhThuTienMat(),
                tk.doanhThuQr(),
                tienDuKien,
                p.tienThucTe(),
                p.tienChenhLech(),
                tk.soHoaDon(),
                p.trangThai()
        );
    }

    private TaiKhoan layTaiKhoan(String tenDangNhap) {
        return jdbc.query("""
                SELECT tk.id, tk.id_chi_nhanh, vt.ma_vai_tro
                FROM tai_khoan tk
                JOIN vai_tro vt ON vt.id = tk.id_vai_tro
                WHERE tk.ten_dang_nhap = ?
                  AND tk.trang_thai = 'HOAT_DONG'
                  AND vt.trang_thai = 'DANG_DUNG'
                """, (rs, i) -> new TaiKhoan(
                rs.getLong("id"),
                rs.getObject("id_chi_nhanh", Long.class),
                rs.getString("ma_vai_tro")
        ), tenDangNhap).stream().findFirst().orElseThrow(
                () -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Tài khoản không hợp lệ."
                )
        );
    }

    private TaiKhoan layTaiKhoanKhoa(String tenDangNhap) {
        return jdbc.query("""
                SELECT tk.id, tk.id_chi_nhanh, vt.ma_vai_tro
                FROM tai_khoan tk
                JOIN vai_tro vt ON vt.id = tk.id_vai_tro
                WHERE tk.ten_dang_nhap = ?
                  AND tk.trang_thai = 'HOAT_DONG'
                  AND vt.trang_thai = 'DANG_DUNG'
                FOR UPDATE
                """, (rs, i) -> new TaiKhoan(
                rs.getLong("id"),
                rs.getObject("id_chi_nhanh", Long.class),
                rs.getString("ma_vai_tro")
        ), tenDangNhap).stream().findFirst().orElseThrow(
                () -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Tài khoản không hợp lệ."
                )
        );
    }

    private Long timPhienDangMo(long idTaiKhoan, boolean khoa) {
        String sql = """
                SELECT p.id FROM phien_thu_ngan p
                JOIN cham_cong_ca cc ON cc.id_phien_thu_ngan=p.id
                JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
                JOIN tai_khoan tk ON tk.id=pc.id_tai_khoan
                JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca AND pc_phien.id_ca_lam_viec=pc.id_ca_lam_viec
                JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec
                JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
                WHERE pc.id_tai_khoan=? AND cc.thoi_gian_ra IS NULL
                  AND tk.id_chi_nhanh=ca.id_chi_nhanh AND cn.trang_thai='HOAT_DONG'
                  AND p.thoi_gian_dong IS NULL AND p.trang_thai='DANG_MO'
                """+(khoa?" FOR UPDATE":"");
        List<Long> ids=jdbc.query(sql,(rs,i)->rs.getLong("id"),idTaiKhoan);
        if(ids.size()>1) throw loiTrung("Tài khoản đang trong nhiều ca.");
        return ids.isEmpty()?null:ids.get(0);
    }

    private void kiemTraThuNgan(TaiKhoan tk) {
        if (!"CASHIER".equals(tk.maVaiTro())) {
            throw loiCam("Chức năng này chỉ dành cho thu ngân.");
        }
    }

    private void kiemTraQuanLy(TaiKhoan tk) {
        if (!"ADMIN".equals(tk.maVaiTro())
                && !"MANAGER".equals(tk.maVaiTro())) {
            throw loiCam("Bạn không có quyền đối soát phiên thu ngân.");
        }

        if ("MANAGER".equals(tk.maVaiTro()) && tk.idChiNhanh() == null) {
            throw loiCam("Tài khoản cửa hàng trưởng chưa được gán chi nhánh.");
        }
    }

    private void kiemTraChiNhanhPhien(long idPhien, TaiKhoan tk) {
        if ("ADMIN".equals(tk.maVaiTro())) return;

        Long idChiNhanh = jdbc.query("""
                SELECT ca.id_chi_nhanh
                FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id = p.id_phan_cong_ca
                JOIN ca_lam_viec ca ON ca.id = pc.id_ca_lam_viec
                WHERE p.id = ?
                """, (rs, i) -> rs.getLong("id_chi_nhanh"), idPhien)
                .stream().findFirst().orElseThrow(
                        () -> new ResponseStatusException(
                                HttpStatus.NOT_FOUND, "Không tìm thấy phiên thu ngân."
                        )
                );

        if (!idChiNhanh.equals(tk.idChiNhanh())) {
            throw loiCam("Bạn không có quyền truy cập phiên của chi nhánh khác.");
        }
    }

    private boolean tienHopLe(BigDecimal tien) {
        return tien != null
                && tien.signum() >= 0
                && tien.stripTrailingZeros().scale() <= 2
                && tien.compareTo(GIOI_HAN_TIEN) <= 0;
    }

    private ResponseStatusException loiNhap(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }

    private ResponseStatusException loiCam(String message) {
        return new ResponseStatusException(HttpStatus.FORBIDDEN, message);
    }

    private ResponseStatusException loiTrung(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }
}
