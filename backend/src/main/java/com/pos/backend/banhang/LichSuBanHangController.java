package com.pos.backend.banhang;

import java.math.BigDecimal;
import java.security.Principal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/lich-su-ban-hang")
@Transactional(readOnly = true)
public class LichSuBanHangController {
    private final JdbcTemplate jdbc;
    public LichSuBanHangController(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    private record NguoiDung(long id, Long idChiNhanh, String vaiTro) {}
    public record LuaChon(long id, String ten) {}
    public record BoLoc(String vaiTro, List<LuaChon> chiNhanh, List<LuaChon> thuNgan) {}
    public record TongHop(long soDon, long soSanPham, BigDecimal doanhThu) {}
    public record Trang<T>(List<T> noiDung, long tongSo, int trang, int kichThuoc) {}
    public record HoaDon(long id, String soHoaDon, long idPhien, long idThuNgan, String tenThuNgan,
        String tenChiNhanh, String tenKhachHang, String thoiGianTao, String thoiGianHoanTat,
        String trangThai, String phuongThuc, String trangThaiThanhToan, BigDecimal tongTienHang,
        BigDecimal tongGiamGia, BigDecimal tienPhaiThanhToan, BigDecimal daThanhToan,
        BigDecimal tienKhachDua, BigDecimal tienTraLai, String tenKhuyenMai, long soSanPham) {}
    public record DongHoaDon(long idSanPham, String maSanPham, String tenSanPham, int soLuong,
        BigDecimal donGia, BigDecimal thanhTien) {}
    public record ChiTietHoaDon(HoaDon hoaDon, List<DongHoaDon> sanPham) {}
    public record LichSu(Trang<HoaDon> danhSach, TongHop tongHop) {}
    public record NhanVien(long id, String hoTen, String tenDangNhap, String soDienThoai,
        String trangThai, long soDon, long soSanPham, BigDecimal doanhThu) {}
    public record LichLamViec(long idCa, String ngayLamViec, String tenCa, String gioBatDau,
        String gioKetThuc, boolean thuNganChinh, String vaoCa, String raCa, String trangThaiPhien) {}
    public record ChiTietNhanVien(NhanVien nhanVien, Trang<LichLamViec> lichLamViec) {}

    // Lấy chi nhánh từ ca thông qua phân công mở phiên, không dùng cột dư ở bảng phiên.
    private static final String FROM = """
        FROM hoa_don h
        JOIN phien_thu_ngan p ON p.id=h.id_phien_thu_ngan
        JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
        JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec
        JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
        JOIN tai_khoan tk ON tk.id=h.id_thu_ngan
        LEFT JOIN khach_hang kh ON kh.id=h.id_khach_hang
        LEFT JOIN thanh_toan t ON t.id_hoa_don=h.id
        LEFT JOIN chuong_trinh_khuyen_mai km ON km.id=h.id_chuong_trinh_khuyen_mai
        """;
    private static final String PAID = "h.trang_thai='DA_THANH_TOAN' AND t.trang_thai='DA_XAC_NHAN'";
    private static final String UNITS = "COALESCE((SELECT SUM(ct.so_luong) FROM chi_tiet_hoa_don ct WHERE ct.id_hoa_don=h.id),0)";
    private static final String SELECT_HD = """
        SELECT h.id,h.so_hoa_don,h.id_phien_thu_ngan,h.id_thu_ngan,tk.ho_ten AS ten_thu_ngan,
        cn.ten_chi_nhanh,COALESCE(kh.ho_ten,'Khách lẻ') AS ten_khach_hang,h.thoi_gian_tao,h.thoi_gian_hoan_tat,
        h.trang_thai,t.phuong_thuc,t.trang_thai AS trang_thai_tt,h.tong_tien_hang,h.tong_giam_gia,
        h.tien_phai_thanh_toan,t.so_tien_thanh_toan,t.so_tien_khach_dua,t.so_tien_tra_lai,
        km.ten_chuong_trinh,
        """ + UNITS + " AS so_san_pham ";
    private static class DieuKien {
        final StringBuilder sql = new StringBuilder(" WHERE 1=1 ");
        final List<Object> args = new ArrayList<>();
        void them(String s, Object... a) {
            sql.append(" AND ").append(s);
            java.util.Collections.addAll(args, a);
        }
        Object[] thamSo(Object... a) {
            List<Object> k = new ArrayList<>(args);
            java.util.Collections.addAll(k, a);
            return k.toArray();
        }
    }
    private ResponseStatusException loi(HttpStatus status, String text) { return new ResponseStatusException(status,text); }
    private NguoiDung nguoiDung(Principal principal) {
        if (principal==null) throw loi(HttpStatus.UNAUTHORIZED,"Vui lòng đăng nhập.");
        var ds=jdbc.query("""
            SELECT tk.id, tk.id_chi_nhanh, vt.ma_vai_tro
            FROM tai_khoan tk JOIN vai_tro vt ON vt.id=tk.id_vai_tro
            WHERE tk.ten_dang_nhap=? AND tk.trang_thai='HOAT_DONG' AND vt.trang_thai='DANG_DUNG'
            """,(rs,i)->new NguoiDung(rs.getLong(1),rs.getObject(2,Long.class),rs.getString(3)),principal.getName());
        if (ds.isEmpty()) throw loi(HttpStatus.FORBIDDEN,"Tài khoản không còn hoạt động.");
        var n=ds.get(0);
        if (!List.of("ADMIN","MANAGER","CASHIER").contains(n.vaiTro()) ||
            ("MANAGER".equals(n.vaiTro()) && n.idChiNhanh()==null))
            throw loi(HttpStatus.FORBIDDEN,"Không có quyền xem lịch sử bán hàng.");
        return n;
    }
    private NguoiDung quanLy(Principal p) {
        var n=nguoiDung(p);
        if (!"MANAGER".equals(n.vaiTro())) throw loi(HttpStatus.FORBIDDEN,"Chức năng dành cho cửa hàng trưởng.");
        return n;
    }
    private DieuKien phamVi(NguoiDung n) {
        var dk=new DieuKien();
        if ("MANAGER".equals(n.vaiTro())) dk.them("ca.id_chi_nhanh=?",n.idChiNhanh());
        if ("CASHIER".equals(n.vaiTro())) dk.them("h.id_thu_ngan=?",n.id());
        return dk;
    }
    private LocalDate docNgay(String s) {
        if (s==null || s.isBlank()) return null;
        try {
            var d=LocalDate.parse(s);
            if (d.getYear()<1900 || d.getYear()>9998) throw new IllegalArgumentException();
            return d;
        } catch (RuntimeException e) { throw loi(HttpStatus.BAD_REQUEST,"Ngày không hợp lệ."); }
    }
    private void locNgay(DieuKien dk,String cot,String tu,String den,boolean timestamp) {
        var a=docNgay(tu); var b=docNgay(den);
        if (a!=null && b!=null && a.isAfter(b)) throw loi(HttpStatus.BAD_REQUEST,"Từ ngày phải trước hoặc bằng đến ngày.");
        if (a!=null) dk.them(cot+">=?",timestamp?Timestamp.valueOf(a.atStartOfDay()):java.sql.Date.valueOf(a));
        if (b!=null) dk.them(cot+"<?",timestamp?Timestamp.valueOf(b.plusDays(1).atStartOfDay()):java.sql.Date.valueOf(b.plusDays(1)));
    }
    private void kiemTraTrang(int trang,int kichThuoc) {
        if(trang<0 || kichThuoc<1 || kichThuoc>100) throw loi(HttpStatus.BAD_REQUEST,"Thông số phân trang không hợp lệ.");
    }
    private String mau(String q) {
        if(q==null || q.isBlank()) return null;
        if(q.length()>200) throw loi(HttpStatus.BAD_REQUEST,"Từ khóa quá dài.");
        return "%"+q.trim().replace("!","!!").replace("%","!%").replace("_","!_")+"%";
    }
    private static String tg(ResultSet rs,String col) throws SQLException {
        var t=rs.getTimestamp(col);
        return t==null?null:t.toLocalDateTime().toString();
    }
    private HoaDon docHoaDon(ResultSet rs,int i) throws SQLException {
        return new HoaDon(rs.getLong("id"),rs.getString("so_hoa_don"),rs.getLong("id_phien_thu_ngan"),
            rs.getLong("id_thu_ngan"),rs.getString("ten_thu_ngan"),rs.getString("ten_chi_nhanh"),
            rs.getString("ten_khach_hang"),tg(rs,"thoi_gian_tao"),tg(rs,"thoi_gian_hoan_tat"),
            rs.getString("trang_thai"),rs.getString("phuong_thuc"),rs.getString("trang_thai_tt"),
            rs.getBigDecimal("tong_tien_hang"),rs.getBigDecimal("tong_giam_gia"),rs.getBigDecimal("tien_phai_thanh_toan"),
            rs.getBigDecimal("so_tien_thanh_toan"),rs.getBigDecimal("so_tien_khach_dua"),rs.getBigDecimal("so_tien_tra_lai"),
            rs.getString("ten_chuong_trinh"),rs.getLong("so_san_pham"));
    }
    @GetMapping("/bo-loc")
    public BoLoc boLoc(Principal principal) {
        var n=nguoiDung(principal); var dk=phamVi(n);
        List<LuaChon> cn="ADMIN".equals(n.vaiTro())?jdbc.query(
            "SELECT id,ten_chi_nhanh FROM chi_nhanh ORDER BY ten_chi_nhanh,id",
            (rs,i)->new LuaChon(rs.getLong(1),rs.getString(2))):List.of();
        List<LuaChon> nv="CASHIER".equals(n.vaiTro())?List.of():jdbc.query(
            "SELECT DISTINCT tk.id,tk.ho_ten "+FROM+dk.sql+" ORDER BY tk.ho_ten,tk.id",
            (rs,i)->new LuaChon(rs.getLong(1),rs.getString(2)),dk.thamSo());
        return new BoLoc(n.vaiTro(),cn,nv);
    }
    @GetMapping("/hoa-don")
    public LichSu hoaDon(Principal p,
            @RequestParam(required=false) String tuNgay,@RequestParam(required=false) String denNgay,
            @RequestParam(required=false) String tuKhoa,@RequestParam(required=false) Long idChiNhanh,
            @RequestParam(required=false) Long idThuNgan,@RequestParam(required=false) Long idPhien,
            @RequestParam(required=false) String phuongThuc,@RequestParam(required=false) String trangThai,
            @RequestParam(defaultValue="0") int trang,@RequestParam(defaultValue="10") int kichThuoc,
            @RequestParam(defaultValue="MOI_NHAT") String sapXep) {
        var n=nguoiDung(p); var dk=phamVi(n); kiemTraTrang(trang,kichThuoc);
        locNgay(dk,"h.thoi_gian_tao",tuNgay,denNgay,true);
        if(idChiNhanh!=null) dk.them("ca.id_chi_nhanh=?",idChiNhanh);
        if(idThuNgan!=null) dk.them("h.id_thu_ngan=?",idThuNgan);
        if(idPhien!=null) dk.them("h.id_phien_thu_ngan=?",idPhien);
        String pattern=mau(tuKhoa);
        if(pattern!=null) dk.them("(h.so_hoa_don LIKE ? ESCAPE '!' OR kh.ho_ten LIKE ? ESCAPE '!' OR tk.ho_ten LIKE ? ESCAPE '!')",pattern,pattern,pattern);
        if(phuongThuc!=null && !phuongThuc.isBlank()) {
            if(!List.of("TIEN_MAT","QR").contains(phuongThuc)) throw loi(HttpStatus.BAD_REQUEST,"Phương thức không hợp lệ.");
            dk.them("t.phuong_thuc=?",phuongThuc);
        }
        if(trangThai!=null && !trangThai.isBlank()) {
            switch(trangThai) {
                case "DA_THANH_TOAN" -> dk.them("("+PAID+")");
                case "CHUA_HOAN_TAT" -> dk.them("(NOT ("+PAID+") OR t.trang_thai IS NULL)");
                default -> throw loi(HttpStatus.BAD_REQUEST,"Trạng thái không hợp lệ.");
            }
        }
        String order=switch(sapXep) {
            case "MOI_NHAT" -> "h.thoi_gian_tao DESC,h.id DESC";
            case "CU_NHAT" -> "h.thoi_gian_tao ASC,h.id ASC";
            case "TIEN_CAO" -> "h.tien_phai_thanh_toan DESC,h.id DESC";
            case "TIEN_THAP" -> "h.tien_phai_thanh_toan ASC,h.id ASC";
            default -> throw loi(HttpStatus.BAD_REQUEST,"Sắp xếp không hợp lệ.");
        };
        String from=FROM+dk.sql;
        Long total=jdbc.queryForObject("SELECT COUNT(*) "+from,Long.class,dk.thamSo());
        var sums=jdbc.queryForObject("SELECT COUNT(*) AS so_don,COALESCE(SUM("+UNITS+"),0) AS so_sp,COALESCE(SUM(t.so_tien_thanh_toan),0) AS doanh_thu "+from+" AND ("+PAID+")",
            (rs,i)->new TongHop(rs.getLong(1),rs.getLong(2),rs.getBigDecimal(3)),dk.thamSo());
        var ds=jdbc.query(SELECT_HD+from+" ORDER BY "+order+" LIMIT ? OFFSET ?",this::docHoaDon,dk.thamSo(kichThuoc,(long)trang*kichThuoc));
        return new LichSu(new Trang<>(ds,total==null?0:total,trang,kichThuoc),sums);
    }
    @GetMapping("/hoa-don/{id}")
    public ChiTietHoaDon chiTiet(@PathVariable long id,Principal p) {
        var dk=phamVi(nguoiDung(p)); dk.them("h.id=?",id);
        var ds=jdbc.query(SELECT_HD+FROM+dk.sql,this::docHoaDon,dk.thamSo());
        if(ds.isEmpty()) throw loi(HttpStatus.NOT_FOUND,"Không tìm thấy hóa đơn trong phạm vi của bạn.");
        var sp=jdbc.query("""
            SELECT ct.id_san_pham,sp.ma_san_pham,sp.ten_san_pham,ct.so_luong,ct.don_gia,ct.thanh_tien
            FROM chi_tiet_hoa_don ct JOIN san_pham sp ON sp.id=ct.id_san_pham
            WHERE ct.id_hoa_don=? ORDER BY ct.id
            """,(rs,i)->new DongHoaDon(rs.getLong(1),rs.getString(2),rs.getString(3),rs.getInt(4),rs.getBigDecimal(5),rs.getBigDecimal(6)),id);
        return new ChiTietHoaDon(ds.get(0),sp);
    }

    private static final String NV_FROM=" FROM tai_khoan nv JOIN vai_tro vt ON vt.id=nv.id_vai_tro ";
    private DieuKien dkNhanVien(NguoiDung n,String tuKhoa,Long id) {
        var dk=new DieuKien(); dk.them("nv.id_chi_nhanh=? AND vt.ma_vai_tro='CASHIER'",n.idChiNhanh());
        if(id!=null) dk.them("nv.id=?",id);
        String pattern=mau(tuKhoa);
        if(pattern!=null) dk.them("(nv.ho_ten LIKE ? ESCAPE '!' OR nv.ten_dang_nhap LIKE ? ESCAPE '!' OR nv.so_dien_thoai LIKE ? ESCAPE '!')",pattern,pattern,pattern);
        return dk;
    }
    private List<NhanVien> docNhanVien(NguoiDung n,DieuKien nv,String tu,String den,int trang,int size,String sapXep) {
        var hd=phamVi(n); locNgay(hd,"h.thoi_gian_tao",tu,den,true);
        hd.them("("+PAID+")");
        String agg="SELECT h.id_thu_ngan,COUNT(*) so_don,COALESCE(SUM("+UNITS+"),0) so_sp,COALESCE(SUM(t.so_tien_thanh_toan),0) doanh_thu "+FROM+hd.sql+" GROUP BY h.id_thu_ngan";
        String order=switch(sapXep) {
            case "TEN" -> "nv.ho_ten,nv.id";
            case "DOANH_THU" -> "doanh_thu DESC,nv.id";
            case "SO_DON" -> "so_don DESC,nv.id";
            default -> throw loi(HttpStatus.BAD_REQUEST,"Sắp xếp không hợp lệ.");
        };
        var args=new ArrayList<>(hd.args); args.addAll(nv.args); args.add(size); args.add((long)trang*size);
        return jdbc.query("""
            SELECT nv.id,nv.ho_ten,nv.ten_dang_nhap,nv.so_dien_thoai,nv.trang_thai,
                COALESCE(s.so_don,0) so_don,COALESCE(s.so_sp,0) so_sp,COALESCE(s.doanh_thu,0) doanh_thu
            """+NV_FROM+" LEFT JOIN ("+agg+") s ON s.id_thu_ngan=nv.id "+nv.sql+" ORDER BY "+order+" LIMIT ? OFFSET ?",
            (rs,i)->new NhanVien(rs.getLong(1),rs.getString(2),rs.getString(3),rs.getString(4),rs.getString(5),rs.getLong(6),rs.getLong(7),rs.getBigDecimal(8)),args.toArray());
    }
    @GetMapping("/nhan-vien")
    public Trang<NhanVien> nhanVien(Principal p,@RequestParam(required=false) String tuKhoa,
            @RequestParam(required=false) String tuNgay,@RequestParam(required=false) String denNgay,
            @RequestParam(defaultValue="0") int trang,@RequestParam(defaultValue="10") int kichThuoc,
            @RequestParam(defaultValue="TEN") String sapXep) {
        var n=quanLy(p); kiemTraTrang(trang,kichThuoc); var nv=dkNhanVien(n,tuKhoa,null);
        var ds=docNhanVien(n,nv,tuNgay,denNgay,trang,kichThuoc,sapXep);
        Long total=jdbc.queryForObject("SELECT COUNT(*) "+NV_FROM+nv.sql,Long.class,nv.thamSo());
        return new Trang<>(ds,total==null?0:total,trang,kichThuoc);
    }
    @GetMapping("/nhan-vien/{id}")
    public ChiTietNhanVien chiTietNhanVien(Principal p,@PathVariable long id,
            @RequestParam(required=false) String tuNgay,@RequestParam(required=false) String denNgay,
            @RequestParam(defaultValue="0") int trang,@RequestParam(defaultValue="10") int kichThuoc) {
        var n=quanLy(p); kiemTraTrang(trang,kichThuoc);
        var ds=docNhanVien(n,dkNhanVien(n,null,id),tuNgay,denNgay,0,1,"TEN");
        if(ds.isEmpty()) throw loi(HttpStatus.NOT_FOUND,"Nhân viên không thuộc chi nhánh của bạn.");
        var dk=new DieuKien(); dk.them("ca.id_chi_nhanh=? AND pc.id_tai_khoan=?",n.idChiNhanh(),id);
        locNgay(dk,"ca.ngay_lam_viec",tuNgay,denNgay,false);
        String from="""
            FROM phan_cong_ca pc JOIN ca_lam_viec ca ON ca.id=pc.id_ca_lam_viec
            LEFT JOIN cham_cong_ca cc ON cc.id_phan_cong_ca=pc.id
            LEFT JOIN phien_thu_ngan p ON p.id=COALESCE(cc.id_phien_thu_ngan,(
                SELECT MAX(p2.id) FROM phien_thu_ngan p2
                JOIN phan_cong_ca pc2 ON pc2.id=p2.id_phan_cong_ca
                WHERE pc2.id_ca_lam_viec=ca.id
            ))
            """+dk.sql;
        Long total=jdbc.queryForObject("SELECT COUNT(*) "+from,Long.class,dk.thamSo());
        var lich=jdbc.query("""
            SELECT ca.id,ca.ngay_lam_viec,COALESCE(ca.ten_ca,ca.loai_ca) ten_ca,ca.gio_bat_dau,ca.gio_ket_thuc,
                pc.la_thu_ngan_chinh,cc.thoi_gian_vao,cc.thoi_gian_ra,p.trang_thai AS trang_thai_phien
            """+from+" ORDER BY ca.gio_bat_dau DESC,ca.id DESC LIMIT ? OFFSET ?",
            (rs,i)->new LichLamViec(rs.getLong("id"),rs.getString("ngay_lam_viec"),rs.getString("ten_ca"),
                tg(rs,"gio_bat_dau"),tg(rs,"gio_ket_thuc"),rs.getBoolean("la_thu_ngan_chinh"),
                tg(rs,"thoi_gian_vao"),tg(rs,"thoi_gian_ra"),rs.getString("trang_thai_phien")),dk.thamSo(kichThuoc,(long)trang*kichThuoc));
        return new ChiTietNhanVien(ds.get(0),new Trang<>(lich,total==null?0:total,trang,kichThuoc));
    }
}
