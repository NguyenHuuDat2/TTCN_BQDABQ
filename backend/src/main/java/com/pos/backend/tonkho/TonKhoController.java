package com.pos.backend.tonkho;

import java.math.BigDecimal;
import java.security.Principal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;

import org.springframework.http.HttpStatus;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;

@RestController
@RequestMapping("/api/ton-kho")
public class TonKhoController {

    private final JdbcTemplate jdbc;

    public TonKhoController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

        public record NhapKhoRequest(
            Long idSanPham,
            Integer soLuong,
            String lyDo
    ) {}

    public record NhapKhoResponse(
            long idTonKho,
            int soLuongHienCo,
            String maChungTu
    ) {}
    public record TonKhoResponse(
            Long id,
            long idChiNhanh,
            String tenChiNhanh,
            long idSanPham,
            String maSanPham,
            String maVach,
            String tenSanPham,
            String donViTinh,
            BigDecimal giaBan,
            int soLuongHienCo,
            int soLuongDaGiu,
            int soLuongKhaDung,
            long soLuongDangVe,
            Integer nguongCanhBao,
            LocalDateTime thoiGianCapNhat,
            String trangThaiSanPham
    ) {}

    public record BienDongResponse(
            long id,
            long idTonKho,
            String tenChiNhanh,
            String maSanPham,
            String tenSanPham,
            String loaiBienDong,
            int soLuongThayDoi,
            String maChungTu,
            String lyDo,
            String tenNguoiThucHien,
            LocalDateTime thoiGianTao
    ) {}

    private record NguoiDung(
            long id,
            String maVaiTro,
            Long idChiNhanh
    ) {}

    public record DongNhapKho(Long idSanPham, BigDecimal soLuong) {}
    public record NhapKhoNhieuRequest(UUID maYeuCau, String lyDo, List<DongNhapKho> sanPham) {}
    public record NhapKhoNhieuResponse(String maChungTu, int soMatHang, long tongSoLuong) {}
    private record DongDaNhap(long idSanPham, int soLuong, String lyDo, Long idNguoi) {}

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> baoLoi(ResponseStatusException ex) {
        return ResponseEntity.status(ex.getStatusCode()).body(Map.of(
                "thongBao", ex.getReason() == null ? "Yêu cầu tồn kho thất bại." : ex.getReason()));
    }

    @PostMapping("/nhap-kho")
    @Transactional
    public NhapKhoResponse nhapKho(@RequestBody NhapKhoRequest request, Principal principal) {
        NguoiDung nguoiDung = kiemTraNguoiNhap(principal);
        if (request == null || request.idSanPham() == null || request.idSanPham() <= 0
                || request.soLuong() == null || request.soLuong() <= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Sản phẩm hoặc số lượng không hợp lệ.");
        }
        return nhapMotMatHang(nguoiDung, request.idSanPham(), request.soLuong(),
                kiemTraLyDo(request.lyDo()), "NK-" + UUID.randomUUID());
    }

    @PostMapping("/nhap-kho/nhieu-san-pham")
    @Transactional
    public NhapKhoNhieuResponse nhapKhoNhieu(@RequestBody NhapKhoNhieuRequest request, Principal principal) {
        NguoiDung nguoiDung = kiemTraNguoiNhap(principal);
        if (request == null || request.maYeuCau() == null || request.sanPham() == null
                || request.sanPham().isEmpty() || request.sanPham().size() > 200) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Vui lòng chọn từ 1 đến 200 mặt hàng và gửi mã yêu cầu.");
        }
        String lyDo = kiemTraLyDo(request.lyDo());
        // TreeMap giu thu tu khoa theo ID, tranh khoa kho nguoc thu tu voi ban hang.
        Map<Long, Integer> ds = new TreeMap<>();
        for (DongNhapKho dong : request.sanPham()) {
            if (dong == null || dong.idSanPham() == null || dong.idSanPham() <= 0 || dong.soLuong() == null) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Dòng sản phẩm không hợp lệ.");
            }
            int sl;
            try { sl = dong.soLuong().intValueExact(); }
            catch (ArithmeticException ex) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Số lượng phải là số nguyên trong giới hạn INT.");
            }
            if (sl <= 0 || ds.putIfAbsent(dong.idSanPham(), sl) != null) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Số lượng phải lớn hơn 0 và không được trùng sản phẩm.");
            }
        }
        String maChungTu = "NK-" + nguoiDung.idChiNhanh() + "-" + request.maYeuCau();
        long tong = ds.values().stream().mapToLong(Integer::longValue).sum();
        // Khoa dong chi nhanh da duoc giu boi kiemTraNguoiNhap: cung ma yeu cau
        // gui lai se khong cong kho lan hai, ke ca hai request den dong thoi.
        List<DongDaNhap> daNhap = jdbc.query("""
                SELECT k.id_san_pham, bd.so_luong_thay_doi, bd.ly_do, bd.id_nguoi_thuc_hien
                FROM bien_dong_kho bd JOIN ton_kho k ON k.id = bd.id_ton_kho
                WHERE k.id_chi_nhanh = ? AND bd.ma_chung_tu = ? AND bd.loai_bien_dong = 'NHAP_KHO'
                FOR UPDATE
                """, (rs, i) -> new DongDaNhap(rs.getLong("id_san_pham"),
                rs.getInt("so_luong_thay_doi"), rs.getString("ly_do"),
                rs.getObject("id_nguoi_thuc_hien", Long.class)), nguoiDung.idChiNhanh(), maChungTu);
        if (!daNhap.isEmpty()) {
            Map<Long, Integer> cu = new TreeMap<>();
            for (DongDaNhap dong : daNhap) {
                if (!lyDo.equals(dong.lyDo()) || !Long.valueOf(nguoiDung.id()).equals(dong.idNguoi())
                        || cu.putIfAbsent(dong.idSanPham(), dong.soLuong()) != null) {
                    throw new ResponseStatusException(HttpStatus.CONFLICT, "Mã yêu cầu đã được sử dụng cho dữ liệu khác.");
                }
            }
            if (!cu.equals(ds)) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "Mã yêu cầu đã được sử dụng cho dữ liệu khác.");
            }
            return new NhapKhoNhieuResponse(maChungTu, ds.size(), tong);
        }
        for (var dong : ds.entrySet()) {
            nhapMotMatHang(nguoiDung, dong.getKey(), dong.getValue(), lyDo, maChungTu);
        }
        return new NhapKhoNhieuResponse(maChungTu, ds.size(), tong);
    }

    private NguoiDung kiemTraNguoiNhap(Principal principal) {
        NguoiDung nguoiDung = layNguoiDung(principal);
        if (!"MANAGER".equals(nguoiDung.maVaiTro()) || nguoiDung.idChiNhanh() == null) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Bạn không có quyền nhập kho.");
        }
        // Khoa chi nhanh cho toan bo transaction nhap kho, khong tin id tu client.
        List<Long> chiNhanh = jdbc.query("""
                SELECT id FROM chi_nhanh WHERE id = ? AND trang_thai = 'HOAT_DONG' FOR UPDATE
                """, (rs, i) -> rs.getLong("id"), nguoiDung.idChiNhanh());
        if (chiNhanh.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Chi nhánh không còn hoạt động.");
        }
        return nguoiDung;
    }

    private String kiemTraLyDo(String giaTri) {
        String lyDo = giaTri == null ? "" : giaTri.strip();
        if (lyDo.isEmpty() || lyDo.length() > 255) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Vui lòng nhập lý do, tối đa 255 ký tự.");
        }
        return lyDo;
    }

    private NhapKhoResponse nhapMotMatHang(NguoiDung nguoiDung, long idSanPham,
                                          int soLuong, String lyDo, String maChungTu) {
        long idChiNhanh = nguoiDung.idChiNhanh();
        Integer tonTai = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM san_pham
                WHERE id = ?
                AND trang_thai = 'DANG_DUNG'
                """, Integer.class, idSanPham);

        if (tonTai == null || tonTai == 0) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Sản phẩm ID " + idSanPham + " không tồn tại hoặc đã ngừng dùng."
            );
        }

        jdbc.update("""
                INSERT INTO ton_kho
                    (id_chi_nhanh, id_san_pham,
                    so_luong_hien_co, nguong_canh_bao,
                    thoi_gian_cap_nhat)
                VALUES (?, ?, 0, NULL, NOW())
                ON DUPLICATE KEY UPDATE id = id
                """, idChiNhanh, idSanPham);

  
        int soDong = jdbc.update("""
                UPDATE ton_kho
                SET so_luong_hien_co = so_luong_hien_co + ?,
                    thoi_gian_cap_nhat = NOW()
                WHERE id_chi_nhanh = ?
                AND id_san_pham = ?
                AND so_luong_hien_co <= ?
                """,
                soLuong,
                idChiNhanh,
                idSanPham,
                Integer.MAX_VALUE - soLuong
        );

        if (soDong != 1) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Không thể cập nhật tồn kho sản phẩm ID " + idSanPham + "."
            );
        }


        Long idTonKho = jdbc.queryForObject("""
                SELECT id
                FROM ton_kho
                WHERE id_chi_nhanh = ?
                AND id_san_pham = ?
                """, Long.class, idChiNhanh, idSanPham);


        jdbc.update("""
                INSERT INTO bien_dong_kho
                    (id_ton_kho, loai_bien_dong,
                    so_luong_thay_doi, ma_chung_tu,
                    ly_do, id_nguoi_thuc_hien,
                    thoi_gian_tao)
                VALUES (?, 'NHAP_KHO', ?, ?, ?, ?, NOW())
                """,
                idTonKho,
                soLuong,
                maChungTu,
                lyDo,
                nguoiDung.id()
        );

        Integer tonMoi = jdbc.queryForObject("""
                SELECT so_luong_hien_co
                FROM ton_kho
                WHERE id = ?
                """, Integer.class, idTonKho);

        return new NhapKhoResponse(idTonKho, tonMoi, maChungTu);
    }

    @GetMapping
    public List<TonKhoResponse> layDanhSach(
            Principal principal,
            Long idChiNhanh
    ) {
        NguoiDung nguoiDung = layNguoiDung(principal);

        Long idLoc = kiemTraPhamVi(nguoiDung, idChiNhanh);

        return jdbc.query("""
                SELECT k.id,
                       cn.id AS id_chi_nhanh,
                       cn.ten_chi_nhanh,
                       sp.id AS id_san_pham,
                       sp.ma_san_pham,
                       sp.ma_vach,
                       sp.ten_san_pham,
                       sp.don_vi_tinh,
                       sp.gia_ban,
                       COALESCE(k.so_luong_hien_co, 0) AS so_luong_hien_co,
                       COALESCE(k.so_luong_da_giu, 0) AS so_luong_da_giu,
                       COALESCE(k.so_luong_hien_co-k.so_luong_da_giu, 0) AS so_luong_kha_dung,
                       COALESCE(dc.dang_ve,0) AS dang_ve,
                       k.nguong_canh_bao,
                       k.thoi_gian_cap_nhat,
                       sp.trang_thai AS trang_thai_san_pham
                FROM chi_nhanh cn
                CROSS JOIN san_pham sp
                LEFT JOIN ton_kho k
                    ON k.id_chi_nhanh = cn.id
                   AND k.id_san_pham = sp.id
                LEFT JOIN (
                    SELECT p.id_chi_nhanh_nhan, c.id_san_pham, SUM(c.so_luong_xuat) AS dang_ve
                    FROM phieu_dieu_chuyen p JOIN chi_tiet_dieu_chuyen c ON c.id_phieu_dieu_chuyen=p.id
                    WHERE p.trang_thai='DANG_VAN_CHUYEN'
                    GROUP BY p.id_chi_nhanh_nhan,c.id_san_pham
                ) dc ON dc.id_chi_nhanh_nhan=cn.id AND dc.id_san_pham=sp.id
                WHERE (? IS NULL OR cn.id = ?)
                  AND (k.id IS NOT NULL OR dc.dang_ve > 0 OR (
                       cn.trang_thai = 'HOAT_DONG'
                       AND sp.trang_thai = 'DANG_DUNG'
                  ))
                ORDER BY cn.ten_chi_nhanh,
                         sp.ten_san_pham,
                         sp.id
                """, (rs, i) -> {
            var thoiGian = rs.getTimestamp("thoi_gian_cap_nhat");
            return new TonKhoResponse(
                rs.getObject("id", Long.class),
                rs.getLong("id_chi_nhanh"),
                rs.getString("ten_chi_nhanh"),
                rs.getLong("id_san_pham"),
                rs.getString("ma_san_pham"),
                rs.getString("ma_vach"),
                rs.getString("ten_san_pham"),
                rs.getString("don_vi_tinh"),
                rs.getBigDecimal("gia_ban"),
                rs.getInt("so_luong_hien_co"),
                rs.getInt("so_luong_da_giu"),
                rs.getInt("so_luong_kha_dung"),
                rs.getLong("dang_ve"),
                (Integer) rs.getObject("nguong_canh_bao"),
                thoiGian == null ? null : thoiGian.toLocalDateTime(),
                rs.getString("trang_thai_san_pham")
            );
        }, idLoc, idLoc);
    }

    @GetMapping("/bien-dong")
    public List<BienDongResponse> layLichSuBienDong(
            Principal principal,
            @RequestParam(name = "idChiNhanh", required = false) Long idChiNhanh,
            @RequestParam(name = "tuLuc", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime tuLuc,
            @RequestParam(name = "denLuc", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime denLuc,
            @RequestParam(name = "boQua", defaultValue = "0") long boQua,
            @RequestParam(name = "gioiHan", defaultValue = "100") int gioiHan,
            @RequestParam(name = "sapXep", defaultValue = "MOI") String sapXep
    ) {
        NguoiDung nguoiDung = layNguoiDung(principal);

        Long idLoc = kiemTraPhamVi(nguoiDung, idChiNhanh);

        // denLuc la moc ket thuc khong bao gom (exclusive).
        if (tuLuc != null && denLuc != null && !tuLuc.isBefore(denLuc)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Thời gian bắt đầu phải trước thời gian kết thúc.");
        }
        if (boQua < 0 || gioiHan < 1 || gioiHan > 101) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Tham số phân trang không hợp lệ.");
        }

        String orderBy = switch (sapXep) {
            case "MOI" -> "bd.thoi_gian_tao DESC, bd.id DESC";
            case "CU" -> "bd.thoi_gian_tao ASC, bd.id ASC";
            case "TEN" -> "sp.ten_san_pham ASC, bd.thoi_gian_tao DESC, bd.id DESC";
            default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Sắp xếp không hợp lệ.");
        };
        return jdbc.query("""
                SELECT bd.id,
                       bd.id_ton_kho,
                       cn.ten_chi_nhanh,
                       sp.ma_san_pham,
                       sp.ten_san_pham,
                       bd.loai_bien_dong,
                       bd.so_luong_thay_doi,
                       bd.ma_chung_tu,
                       bd.ly_do,
                       tk.ho_ten AS ten_nguoi_thuc_hien,
                       bd.thoi_gian_tao
                FROM bien_dong_kho bd
                JOIN ton_kho k ON k.id = bd.id_ton_kho
                JOIN chi_nhanh cn ON cn.id = k.id_chi_nhanh
                JOIN san_pham sp ON sp.id = k.id_san_pham
                LEFT JOIN tai_khoan tk
                       ON tk.id = bd.id_nguoi_thuc_hien
                WHERE (? IS NULL OR k.id_chi_nhanh = ?)
                  AND (? IS NULL OR bd.thoi_gian_tao >= ?)
                  AND (? IS NULL OR bd.thoi_gian_tao < ?)
                ORDER BY %s
                LIMIT ? OFFSET ?
                """.formatted(orderBy), (rs, i) -> new BienDongResponse(
                rs.getLong("id"),
                rs.getLong("id_ton_kho"),
                rs.getString("ten_chi_nhanh"),
                rs.getString("ma_san_pham"),
                rs.getString("ten_san_pham"),
                rs.getString("loai_bien_dong"),
                rs.getInt("so_luong_thay_doi"),
                rs.getString("ma_chung_tu"),
                rs.getString("ly_do"),
                rs.getString("ten_nguoi_thuc_hien"),
                rs.getTimestamp("thoi_gian_tao").toLocalDateTime()
        ), idLoc, idLoc, tuLuc, tuLuc, denLuc, denLuc, gioiHan, boQua);
    }

    public record TrangBienDong(List<BienDongResponse> danhSach, long tong) {}

    @GetMapping("/bien-dong/phan-trang")
    @Transactional(readOnly = true)
    public TrangBienDong layTrangBienDong(
            Principal principal,
            @RequestParam(name = "idChiNhanh", required = false) Long idChiNhanh,
            @RequestParam(name = "tuLuc", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime tuLuc,
            @RequestParam(name = "denLuc", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime denLuc,
            @RequestParam(name = "trang", defaultValue = "0") int trang,
            @RequestParam(name = "kichThuoc", defaultValue = "10") int kichThuoc,
            @RequestParam(name = "sapXep", defaultValue = "MOI") String sapXep
    ) {
        if (trang < 0 || trang > 100000 || kichThuoc < 1 || kichThuoc > 100) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Tham số phân trang không hợp lệ.");
        }
        // Reuse validation, authorization and SQL ordering from the original endpoint.
        List<BienDongResponse> danhSach = layLichSuBienDong(principal, idChiNhanh, tuLuc, denLuc,
                (long) trang * kichThuoc, kichThuoc, sapXep);
        Long idLoc = kiemTraPhamVi(layNguoiDung(principal), idChiNhanh);
        Long tong = jdbc.queryForObject("""
                SELECT COUNT(*)
                FROM bien_dong_kho bd
                JOIN ton_kho k ON k.id = bd.id_ton_kho
                JOIN chi_nhanh cn ON cn.id = k.id_chi_nhanh
                JOIN san_pham sp ON sp.id = k.id_san_pham
                WHERE (? IS NULL OR k.id_chi_nhanh = ?)
                  AND (? IS NULL OR bd.thoi_gian_tao >= ?)
                  AND (? IS NULL OR bd.thoi_gian_tao < ?)
                """, Long.class, idLoc, idLoc, tuLuc, tuLuc, denLuc, denLuc);
        return new TrangBienDong(danhSach, tong == null ? 0L : tong);
    }

    private NguoiDung layNguoiDung(Principal principal) {
        if (principal == null) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Bạn cần đăng nhập."
            );
        }

        return jdbc.query("""
                SELECT tk.id,
                       vt.ma_vai_tro,
                       tk.id_chi_nhanh
                FROM tai_khoan tk
                JOIN vai_tro vt ON vt.id = tk.id_vai_tro
                WHERE tk.ten_dang_nhap = ?
                  AND tk.trang_thai = 'HOAT_DONG'
                  AND vt.trang_thai = 'DANG_DUNG'
                """, (rs, i) -> new NguoiDung(
                rs.getLong("id"),
                rs.getString("ma_vai_tro"),
                rs.getObject("id_chi_nhanh", Long.class)
        ), principal.getName()).stream().findFirst().orElseThrow(
                () -> new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Tài khoản không hợp lệ."
                )
        );
    }

    private Long kiemTraPhamVi(
            NguoiDung nguoiDung,
            Long idChiNhanh
    ) {
        if ("MANAGER".equals(nguoiDung.maVaiTro())) {
            if (nguoiDung.idChiNhanh() == null) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Tài khoản chưa được gán chi nhánh."
                );
            }

            if (idChiNhanh != null
                    && !idChiNhanh.equals(nguoiDung.idChiNhanh())) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Bạn chỉ được xem tồn kho chi nhánh của mình."
                );
            }

            return nguoiDung.idChiNhanh();
        }

        if ("ADMIN".equals(nguoiDung.maVaiTro())) {
            if (idChiNhanh != null) {
                Integer tonTai = jdbc.queryForObject(
                        "SELECT COUNT(*) FROM chi_nhanh WHERE id = ?",
                        Integer.class,
                        idChiNhanh
                );

                if (tonTai == null || tonTai == 0) {
                    throw new ResponseStatusException(
                            HttpStatus.NOT_FOUND,
                            "Không tìm thấy chi nhánh."
                    );
                }
            }

            return idChiNhanh;
        }

        throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Bạn không có quyền xem tồn kho."
        );
    }
}
