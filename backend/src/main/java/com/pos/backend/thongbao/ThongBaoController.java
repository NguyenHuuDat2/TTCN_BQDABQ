package com.pos.backend.thongbao;

import java.security.Principal;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;


@RestController
@RequestMapping({"/api/thong-bao", "/api/quan-ly/thong-bao"})
public class ThongBaoController {
    private final JdbcTemplate jdbc;

    public ThongBaoController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }


    public record ThongBaoHeader(long id, String tieuDe, String noiDung,
                                 String loai, String thoiGian, boolean daDoc,
                                 String doiTuongLienQuan, Long idDoiTuongLienQuan) {}

    public record KetQua(long id, String thongBao) {}

    private long layIdTaiKhoan(Principal principal) {
        if (principal == null) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Cần đăng nhập.");
        }
        List<Long> ids = jdbc.query("""
                SELECT t.id FROM tai_khoan t
                JOIN vai_tro v ON v.id = t.id_vai_tro
                LEFT JOIN chi_nhanh cn ON cn.id = t.id_chi_nhanh
                WHERE t.ten_dang_nhap = ? AND t.trang_thai = 'HOAT_DONG'
                  AND v.trang_thai = 'DANG_DUNG'
                  AND (v.ma_vai_tro = 'ADMIN' OR
                       (v.ma_vai_tro IN ('MANAGER','CASHIER') AND cn.trang_thai = 'HOAT_DONG'))
                """, (rs, i) -> rs.getLong("id"), principal.getName());
        if (ids.size() != 1) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Tài khoản không hợp lệ.");
        }
        return ids.get(0);
    }

    public record DanhSachThongBao(List<ThongBaoHeader> danhSach, long soChuaDoc) {}

    @GetMapping("/tong-hop")
    @Transactional(readOnly = true)
    public DanhSachThongBao tongHop(Principal principal) {
        long id = layIdTaiKhoan(principal);
        Long soChuaDoc = jdbc.queryForObject("""
                SELECT COUNT(*) FROM thong_bao
                WHERE id_tai_khoan_nhan = ? AND thoi_gian_da_doc IS NULL
                """, Long.class, id);
        return new DanhSachThongBao(docDanhSach(id), soChuaDoc == null ? 0 : soChuaDoc);
    }


    @GetMapping
    public List<ThongBaoHeader> danhSach(Principal principal) {
        return docDanhSach(layIdTaiKhoan(principal));
    }

    private List<ThongBaoHeader> docDanhSach(long idTaiKhoan) {
        return jdbc.query("""
                SELECT id, tieu_de, noi_dung, loai_thong_bao,
                       thoi_gian_tao, thoi_gian_da_doc,
                       doi_tuong_lien_quan, id_doi_tuong_lien_quan
                FROM thong_bao
                WHERE id_tai_khoan_nhan = ?
                ORDER BY (thoi_gian_da_doc IS NULL) DESC, thoi_gian_tao DESC, id DESC
                LIMIT 100
                """, (rs, i) -> new ThongBaoHeader(
                rs.getLong("id"), rs.getString("tieu_de"), rs.getString("noi_dung"),
                rs.getString("loai_thong_bao"),
                rs.getTimestamp("thoi_gian_tao").toLocalDateTime().toString(),
                rs.getTimestamp("thoi_gian_da_doc") != null,
                rs.getString("doi_tuong_lien_quan"),
                docIdLienQuan(rs)
        ), idTaiKhoan);
    }

    private Long docIdLienQuan(java.sql.ResultSet rs) throws java.sql.SQLException {
        long value = rs.getLong("id_doi_tuong_lien_quan");
        return rs.wasNull() ? null : value;
    }

    @PutMapping("/da-doc-tat-ca")
    @Transactional
    public void daDocTatCa(Principal principal) {
        long id = layIdTaiKhoan(principal);
        jdbc.update("""
                UPDATE thong_bao SET thoi_gian_da_doc = NOW()
                WHERE id_tai_khoan_nhan = ? AND thoi_gian_da_doc IS NULL
                """, id);
    }

    @PutMapping("/{id}/da-doc")
    @Transactional
    public KetQua daDoc(Principal principal, @PathVariable("id") long id) {
        long idTaiKhoan = layIdTaiKhoan(principal);
        // Khóa đúng thông báo thuộc tài khoản hiện tại; PUT lặp vẫn thành công.
        List<Long> ids = jdbc.query("""
                SELECT id FROM thong_bao
                WHERE id = ? AND id_tai_khoan_nhan = ? FOR UPDATE
                """, (rs, i) -> rs.getLong("id"), id, idTaiKhoan);
        if (ids.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy thông báo.");
        }
        jdbc.update("""
                UPDATE thong_bao SET thoi_gian_da_doc = COALESCE(thoi_gian_da_doc, NOW())
                WHERE id = ? AND id_tai_khoan_nhan = ?
                """, id, idTaiKhoan);
        return new KetQua(id, "Đã đọc.");
    }
}
