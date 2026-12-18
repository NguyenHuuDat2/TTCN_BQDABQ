package com.pos.backend.banhang;

import java.math.BigDecimal;
import java.security.Principal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/bao-cao-pos")
@Transactional(readOnly = true)
public class BaoCaoPosController {
    private final JdbcTemplate jdbc;
    private static final ZoneId VN = ZoneId.of("Asia/Ho_Chi_Minh");
    public BaoCaoPosController(JdbcTemplate jdbc) { this.jdbc=jdbc; }

    private record NguoiDung(long id, Long idChiNhanh, String vaiTro, String hoTen, String tenChiNhanh) {}
    private record Ky(LocalDate tu, LocalDate den) {}
    public record LuaChon(long id,String ten) {}
    public record BoLoc(String vaiTro,String hoTen,String tenChiNhanh,List<LuaChon> chiNhanh) {}
    public record TongHop(long soDon,long soSanPham,BigDecimal tienHang,BigDecimal giamGia,
        BigDecimal doanhThu,BigDecimal tienMat,BigDecimal qr,BigDecimal khac) {}
    public record DongDoanhSo(String khoa,String ten,String phu,Long idChiNhanh,long soDon,long soSanPham,
        BigDecimal tienHang,BigDecimal giamGia,BigDecimal doanhThu,BigDecimal tienMat,BigDecimal qr,BigDecimal khac) {}
    public record Trang<T>(List<T> noiDung,long tongSo,int trang,int kichThuoc) {}
    public record BaoCaoDoanhSo(String tuNgay,String denNgay,TongHop tongHop,List<DongDoanhSo> theoNgay,
        Trang<DongDoanhSo> bang,String nhom) {}
    public record HoaDonGanDay(long id,String soHoaDon,String thoiGian,String tenThuNgan,String tenChiNhanh,
        String phuongThuc,BigDecimal doanhThu) {}
    public record CanhBao(long phienDangMo,long choDoiSoat,long lechQuyChuaDoiSoat,long sapHet,
        long hetHang,long dieuChuyenChoDuyet,long dieuChuyenDangVanChuyen,long dieuChuyenChoXuLy) {}
    public record PhienCaNhan(long idPhien,String tenCa,String tenChiNhanh,String vaoCa,boolean thuNganChinh,
        TongHop doanhSoCaNhan) {}
    public record TongQuan(BoLoc nguoiDung,String ngay,String capNhat,TongHop homNay,TongHop homQua,
        List<DongDoanhSo> bayNgay,List<DongDoanhSo> noiBat,List<HoaDonGanDay> hoaDonGanDay,
        CanhBao canhBao,PhienCaNhan phienCaNhan) {}
    public record TonKhoDong(long idChiNhanh,String tenChiNhanh,long maHang,long tonHienCo,long daGiu,
        long khaDung,long sapHet,long hetHang) {}
    public record BienDongDong(long idChiNhanh,String tenChiNhanh,String loai,long soLan,long tang,long giam,long rong) {}
    public record DieuChuyenDong(String trangThai,long soPhieu) {}
    public record PhienDong(long idPhien,String ngayLamViec,String tenChiNhanh,String tenThuNgan,
        String trangThai,String thoiGianDong,BigDecimal tienDuKien,BigDecimal tienThucTe,BigDecimal chenhLech,
        String nguoiDoiSoat,String thoiGianDoiSoat) {}
    public record DoiSoatTong(long soPhien,long choDoiSoat,long daDoiSoat,long soPhienLech,
        BigDecimal tongThieu,BigDecimal tongThua,BigDecimal chenhLechRong) {}
    public record BaoCaoDoiSoat(DoiSoatTong tongHop,Trang<PhienDong> bang) {}
    public record BaoCaoKho(List<TonKhoDong> tonHienTai, List<BienDongDong> bienDong,List<DieuChuyenDong> dieuChuyen) {}

    // Cả schema cũ và mới đều có đường dẫn phiên -> phân công -> ca làm việc.
    private static final String SALES = """
        FROM hoa_don h
        JOIN thanh_toan t ON t.id_hoa_don=h.id
        JOIN phien_thu_ngan p ON p.id=h.id_phien_thu_ngan
        JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
        JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec
        JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
        JOIN tai_khoan nv ON nv.id=h.id_thu_ngan
        """;
    private static final String PAID="h.trang_thai='DA_THANH_TOAN' AND t.trang_thai='DA_XAC_NHAN'";
    private static final String UNITS="COALESCE((SELECT SUM(ct.so_luong) FROM chi_tiet_hoa_don ct WHERE ct.id_hoa_don=h.id),0)";
    private static final String METRICS="COUNT(*) so_don,COALESCE(SUM("+UNITS+"),0) so_sp,"+
        "COALESCE(SUM(h.tong_tien_hang),0) tien_hang,COALESCE(SUM(h.tong_giam_gia),0) giam_gia,"+
        "COALESCE(SUM(t.so_tien_thanh_toan),0) doanh_thu,"+
        "COALESCE(SUM(CASE WHEN t.phuong_thuc='TIEN_MAT' THEN t.so_tien_thanh_toan ELSE 0 END),0) tien_mat,"+
        "COALESCE(SUM(CASE WHEN t.phuong_thuc='QR' THEN t.so_tien_thanh_toan ELSE 0 END),0) qr,"+
        "COALESCE(SUM(CASE WHEN t.phuong_thuc NOT IN ('TIEN_MAT','QR') THEN t.so_tien_thanh_toan ELSE 0 END),0) khac ";
    private static final class DK {
        final StringBuilder sql=new StringBuilder(" WHERE 1=1 ");
        final List<Object> args=new ArrayList<>();
        void add(String clause,Object... vals){sql.append(" AND (").append(clause).append(") ");java.util.Collections.addAll(args,vals);}
        Object[] params(Object... extras){var a=new ArrayList<>(args);java.util.Collections.addAll(a,extras);return a.toArray();}
    }
    private ResponseStatusException loi(HttpStatus status,String msg){return new ResponseStatusException(status,msg);}
    private NguoiDung nguoiDung(Principal principal){
        if(principal==null)throw loi(HttpStatus.UNAUTHORIZED,"Vui lòng đăng nhập.");
        var ds=jdbc.query("""
            SELECT tk.id,tk.id_chi_nhanh,vt.ma_vai_tro,tk.ho_ten,cn.ten_chi_nhanh
            FROM tai_khoan tk JOIN vai_tro vt ON vt.id=tk.id_vai_tro
            LEFT JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh
            WHERE tk.ten_dang_nhap=? AND tk.trang_thai='HOAT_DONG' AND vt.trang_thai='DANG_DUNG'
            """,(r,i)->new NguoiDung(r.getLong(1),r.getObject(2,Long.class),r.getString(3),r.getString(4),r.getString(5)),principal.getName());
        if(ds.isEmpty())throw loi(HttpStatus.FORBIDDEN,"Tài khoản không hoạt động.");
        var n=ds.get(0);
        if(!List.of("ADMIN","MANAGER","CASHIER").contains(n.vaiTro())||("MANAGER".equals(n.vaiTro())&&n.idChiNhanh()==null))
            throw loi(HttpStatus.FORBIDDEN,"Không có quyền xem báo cáo.");
        return n;
    }
    private boolean admin(NguoiDung n){return "ADMIN".equals(n.vaiTro());}
    private boolean cashier(NguoiDung n){return "CASHIER".equals(n.vaiTro());}
    private void quanLy(NguoiDung n){if(cashier(n))throw loi(HttpStatus.FORBIDDEN,"Chỉ quản lý và admin được xem báo cáo vận hành.");}
    private Long chiNhanh(NguoiDung n,Long id){
        if(id!=null && id<=0)throw loi(HttpStatus.BAD_REQUEST,"Chi nhánh không hợp lệ.");
        if(admin(n))return id;
        if(cashier(n)){if(id!=null)throw loi(HttpStatus.FORBIDDEN,"Thu ngân chỉ xem doanh số của mình.");return null;}
        if(id!=null && !id.equals(n.idChiNhanh()))throw loi(HttpStatus.FORBIDDEN,"Không có quyền xem chi nhánh khác.");
        return n.idChiNhanh();
    }
    private BoLoc boLoc(NguoiDung n){
        var cn=admin(n)?jdbc.query("SELECT id,ten_chi_nhanh FROM chi_nhanh ORDER BY ten_chi_nhanh,id",
            (r,i)->new LuaChon(r.getLong(1),r.getString(2))):List.<LuaChon>of();
        return new BoLoc(n.vaiTro(),n.hoTen(),n.tenChiNhanh(),cn);
    }
    private LocalDate today(){return LocalDate.now(VN);}
    private Ky ky(String tu,String den){
        try {
            LocalDate b=den==null||den.isBlank()?today():LocalDate.parse(den);
            LocalDate a=tu==null||tu.isBlank()?b.withDayOfMonth(1):LocalDate.parse(tu);
            if(a.isAfter(b)||ChronoUnit.DAYS.between(a,b)>365||a.getYear()<1900||b.getYear()>9998)
                throw new IllegalArgumentException();
            return new Ky(a,b);
        }catch(RuntimeException e){throw loi(HttpStatus.BAD_REQUEST,"Khoảng ngày không hợp lệ; tối đa 366 ngày.");}
    }
    private void time(DK d,String col,Ky k){
        d.add(col+">=? AND "+col+"<?",Timestamp.valueOf(k.tu().atStartOfDay()),Timestamp.valueOf(k.den().plusDays(1).atStartOfDay()));
    }
    private DK saleScope(NguoiDung n,Long cn,Ky k,Long idPhien){
        DK d=new DK(); d.add(PAID);
        if(cn!=null)d.add("ca.id_chi_nhanh=?",cn);
        if(cashier(n))d.add("h.id_thu_ngan=?",n.id());
        if(k!=null)time(d,"h.thoi_gian_tao",k);
        if(idPhien!=null)d.add("p.id=?",idPhien);
        return d;
    }
    private TongHop tongHop(DK d){
        return jdbc.queryForObject("SELECT "+METRICS+SALES+d.sql,(r,i)->new TongHop(r.getLong("so_don"),r.getLong("so_sp"),
            r.getBigDecimal("tien_hang"),r.getBigDecimal("giam_gia"),r.getBigDecimal("doanh_thu"),
            r.getBigDecimal("tien_mat"),r.getBigDecimal("qr"),r.getBigDecimal("khac")),d.params());
    }
    private DongDoanhSo dong(ResultSet r,int i)throws SQLException{
        return new DongDoanhSo(r.getString("khoa"),r.getString("ten"),r.getString("phu"),r.getObject("id_chi_nhanh",Long.class),r.getLong("so_don"),
            r.getLong("so_sp"),r.getBigDecimal("tien_hang"),r.getBigDecimal("giam_gia"),r.getBigDecimal("doanh_thu"),
            r.getBigDecimal("tien_mat"),r.getBigDecimal("qr"),r.getBigDecimal("khac"));
    }
    private String queryNhom(DK d,String nhom){
        String select;String group;String from=SALES;String m=METRICS;
        switch(nhom){
            case "NGAY" -> {select="DATE(h.thoi_gian_tao) khoa,DATE(h.thoi_gian_tao) ten,NULL phu,NULL id_chi_nhanh,";group="DATE(h.thoi_gian_tao)";}
            case "CHI_NHANH" -> {select="cn.id khoa,cn.ten_chi_nhanh ten,NULL phu,cn.id id_chi_nhanh,";group="cn.id,cn.ten_chi_nhanh";}
            case "NHAN_VIEN" -> {select="nv.id khoa,nv.ho_ten ten,cn.ten_chi_nhanh phu,cn.id id_chi_nhanh,";group="nv.id,nv.ho_ten,cn.id,cn.ten_chi_nhanh";}
            case "PHIEN" -> {select="p.id khoa,COALESCE(ca.ten_ca,ca.loai_ca) ten,cn.ten_chi_nhanh phu,cn.id id_chi_nhanh,";group="p.id,ca.ten_ca,ca.loai_ca,cn.id,cn.ten_chi_nhanh";}
            case "SAN_PHAM" -> {
                select="sp.id khoa,sp.ten_san_pham ten,sp.ma_san_pham phu,NULL id_chi_nhanh,";
                from=SALES+" JOIN chi_tiet_hoa_don ct ON ct.id_hoa_don=h.id JOIN san_pham sp ON sp.id=ct.id_san_pham ";
                m="COUNT(DISTINCT h.id) so_don,COALESCE(SUM(ct.so_luong),0) so_sp,COALESCE(SUM(ct.thanh_tien),0) tien_hang,NULL giam_gia,NULL doanh_thu,NULL tien_mat,NULL qr,NULL khac ";
                group="sp.id,sp.ten_san_pham,sp.ma_san_pham";
            }
            default -> throw loi(HttpStatus.BAD_REQUEST,"Nhóm báo cáo không hợp lệ.");
        }
        return "SELECT "+select+m+from+d.sql+" GROUP BY "+group;
    }
    private String order(String nhom,String sort){
        return switch(sort){
            case "DOANH_THU" -> ("SAN_PHAM".equals(nhom)?"tien_hang":"doanh_thu")+" DESC,khoa,id_chi_nhanh,phu";
            case "SO_LUONG" -> "so_sp DESC,khoa,id_chi_nhanh,phu";
            case "TEN" -> "ten ASC,khoa,id_chi_nhanh,phu";
            case "MOI_NHAT" -> "NGAY".equals(nhom)?"khoa DESC":"khoa DESC,id_chi_nhanh,phu";
            default -> throw loi(HttpStatus.BAD_REQUEST,"Sắp xếp không hợp lệ.");
        };
    }
    private void page(int p,int size){
        if(p<0||p>100000||size<1||size>100)throw loi(HttpStatus.BAD_REQUEST,"Phân trang không hợp lệ.");
    }
    private List<DongDoanhSo> trend(DK d,Ky k){
        var rows=jdbc.query(queryNhom(d,"NGAY")+" ORDER BY khoa",this::dong,d.params());
        var map=new java.util.HashMap<String,DongDoanhSo>();for(var x:rows)map.put(x.khoa(),x);
        var out=new ArrayList<DongDoanhSo>();
        for(LocalDate date=k.tu();!date.isAfter(k.den());date=date.plusDays(1)){
            String s=date.toString();BigDecimal z=BigDecimal.ZERO;
            out.add(map.getOrDefault(s,new DongDoanhSo(s,s,null,null,0,0,z,z,z,z,z,z)));
        }return out;
    }
    @GetMapping("/bo-loc")
    public BoLoc layBoLoc(Principal principal){return boLoc(nguoiDung(principal));}

    @GetMapping("/doanh-so")
    public BaoCaoDoanhSo doanhSo(Principal principal,@RequestParam(name="tuNgay",required=false) String tuNgay,
        @RequestParam(name="denNgay",required=false) String denNgay,@RequestParam(name="idChiNhanh",required=false) Long idChiNhanh,
        @RequestParam(name="nhom",defaultValue="NGAY") String nhom,@RequestParam(name="sapXep",defaultValue="MOI_NHAT") String sapXep,
        @RequestParam(name="trang",defaultValue="0") int trang,@RequestParam(name="kichThuoc",defaultValue="10") int kichThuoc){
        var n=nguoiDung(principal);var cn=chiNhanh(n,idChiNhanh);var k=ky(tuNgay,denNgay);page(trang,kichThuoc);
        if(cashier(n)&&!List.of("NGAY","SAN_PHAM","PHIEN").contains(nhom))throw loi(HttpStatus.FORBIDDEN,"Chỉ xem doanh số cá nhân.");
        var d=saleScope(n,cn,k,null);String q=queryNhom(d,nhom);
        Long count=jdbc.queryForObject("SELECT COUNT(*) FROM ("+q+") bc",Long.class,d.params());
        var rows=jdbc.query(q+" ORDER BY "+order(nhom,sapXep)+" LIMIT ? OFFSET ?",this::dong,d.params(kichThuoc,(long)trang*kichThuoc));
        return new BaoCaoDoanhSo(k.tu().toString(),k.den().toString(),tongHop(d),trend(d,k),new Trang<>(rows,count==null?0:count,trang,kichThuoc),nhom);
    }
    private DK branch(String col,Long cn){DK d=new DK();if(cn!=null)d.add(col+"=?",cn);return d;}
    private DK transfer(Long cn){DK d=new DK();if(cn!=null)d.add("dc.id_chi_nhanh_xuat=? OR dc.id_chi_nhanh_nhan=?",cn,cn);return d;}
    private CanhBao canhBao(Long cn){
        DK p=branch("ca.id_chi_nhanh",cn),s=branch("tk.id_chi_nhanh",cn),d=transfer(cn);
        long[] phien=jdbc.queryForObject("""
            SELECT COALESCE(SUM(CASE WHEN p.trang_thai='DANG_MO' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.trang_thai='CHO_DOI_SOAT' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.trang_thai='CHO_DOI_SOAT' AND COALESCE(p.tien_chenh_lech,0)<>0 THEN 1 ELSE 0 END),0)
            FROM phien_thu_ngan p JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca
            JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec
            """+p.sql,(r,i)->new long[]{r.getLong(1),r.getLong(2),r.getLong(3)},p.params());
        long[] kho=jdbc.queryForObject("""
            SELECT COALESCE(SUM(CASE WHEN tk.so_luong_hien_co-tk.so_luong_da_giu>0 AND tk.nguong_canh_bao IS NOT NULL
              AND tk.so_luong_hien_co-tk.so_luong_da_giu<=tk.nguong_canh_bao THEN 1 ELSE 0 END),0),
              COALESCE(SUM(CASE WHEN tk.so_luong_hien_co-tk.so_luong_da_giu=0 THEN 1 ELSE 0 END),0)
            FROM ton_kho tk JOIN san_pham sp ON sp.id=tk.id_san_pham
            JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh
            """+s.sql+" AND cn.trang_thai='HOAT_DONG' AND sp.trang_thai='DANG_DUNG'",
            (r,i)->new long[]{r.getLong(1),r.getLong(2)},s.params());
        long[] dc=jdbc.queryForObject("""
            SELECT COALESCE(SUM(CASE WHEN dc.trang_thai='CHO_DUYET' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN dc.trang_thai='DANG_VAN_CHUYEN' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN dc.trang_thai='CHO_XU_LY' THEN 1 ELSE 0 END),0)
            FROM phieu_dieu_chuyen dc
            """+d.sql,(r,i)->new long[]{r.getLong(1),r.getLong(2),r.getLong(3)},d.params());
        return new CanhBao(phien[0],phien[1],phien[2],kho[0],kho[1],dc[0],dc[1],dc[2]);
    }
    private PhienCaNhan caNhan(NguoiDung n){
        record Ca(long id,String ten,String cn,String vao,boolean chinh){}
        var ds=jdbc.query("""
            SELECT p.id,COALESCE(ca.ten_ca,ca.loai_ca),cn.ten_chi_nhanh,cc.thoi_gian_vao,pc.la_thu_ngan_chinh
            FROM cham_cong_ca cc JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
            JOIN phien_thu_ngan p ON p.id=cc.id_phien_thu_ngan
            JOIN phan_cong_ca pc_phien ON pc_phien.id=p.id_phan_cong_ca AND pc_phien.id_ca_lam_viec=pc.id_ca_lam_viec
            JOIN ca_lam_viec ca ON ca.id=pc_phien.id_ca_lam_viec JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
            WHERE pc.id_tai_khoan=? AND cc.thoi_gian_ra IS NULL AND p.trang_thai='DANG_MO'
            AND ca.id_chi_nhanh=? AND cn.trang_thai='HOAT_DONG' ORDER BY cc.thoi_gian_vao DESC,p.id DESC LIMIT 1
            """,(r,i)->new Ca(r.getLong(1),r.getString(2),r.getString(3),r.getTimestamp(4).toLocalDateTime().toString(),r.getBoolean(5)),n.id(),n.idChiNhanh());
        if(ds.isEmpty())return null;
        var c=ds.get(0);return new PhienCaNhan(c.id(),c.ten(),c.cn(),c.vao(),c.chinh(),tongHop(saleScope(n,null,null,c.id())));
    }
    @GetMapping("/tong-quan")
    public TongQuan tongQuan(Principal principal,@RequestParam(name="idChiNhanh",required=false) Long idChiNhanh){
        var n=nguoiDung(principal);Long cn=chiNhanh(n,idChiNhanh);LocalDate now=today();Ky k=new Ky(now,now),seven=new Ky(now.minusDays(6),now);
        var d=saleScope(n,cn,k,null);
        var recent=jdbc.query("SELECT h.id,h.so_hoa_don,h.thoi_gian_tao,nv.ho_ten,cn.ten_chi_nhanh,t.phuong_thuc,t.so_tien_thanh_toan "+
            SALES+d.sql+" ORDER BY h.thoi_gian_tao DESC,h.id DESC LIMIT 5",
            (r,i)->new HoaDonGanDay(r.getLong(1),r.getString(2),r.getTimestamp(3).toLocalDateTime().toString(),r.getString(4),r.getString(5),r.getString(6),r.getBigDecimal(7)),d.params());
        String nhom=admin(n)&&cn==null?"CHI_NHANH":cashier(n)?"SAN_PHAM":"NHAN_VIEN";
        var top=jdbc.query(queryNhom(d,nhom)+" ORDER BY "+order(nhom,"DOANH_THU")+" LIMIT 5",this::dong,d.params());
        return new TongQuan(boLoc(n),now.toString(),LocalDateTime.now(VN).withNano(0).toString(),tongHop(d),
            tongHop(saleScope(n,cn,new Ky(now.minusDays(1),now.minusDays(1)),null)),trend(saleScope(n,cn,seven,null),seven),top,recent,
            cashier(n)?null:canhBao(cn),cashier(n)?caNhan(n):null);
    }
    @GetMapping("/kho")
    public BaoCaoKho kho(Principal principal,@RequestParam(name="tuNgay",required=false) String tuNgay,
        @RequestParam(name="denNgay",required=false) String denNgay,@RequestParam(name="idChiNhanh",required=false) Long idChiNhanh){
        var n=nguoiDung(principal);quanLy(n);Long cn=chiNhanh(n,idChiNhanh);Ky k=ky(tuNgay,denNgay);
        var s=branch("tk.id_chi_nhanh",cn);
        var stock=jdbc.query("""
            SELECT cn.id,cn.ten_chi_nhanh,COUNT(*),COALESCE(SUM(tk.so_luong_hien_co),0),COALESCE(SUM(tk.so_luong_da_giu),0),
              COALESCE(SUM(tk.so_luong_hien_co-tk.so_luong_da_giu),0),
              COALESCE(SUM(CASE WHEN tk.so_luong_hien_co-tk.so_luong_da_giu>0 AND tk.nguong_canh_bao IS NOT NULL
                AND tk.so_luong_hien_co-tk.so_luong_da_giu<=tk.nguong_canh_bao THEN 1 ELSE 0 END),0),
              COALESCE(SUM(CASE WHEN tk.so_luong_hien_co-tk.so_luong_da_giu=0 THEN 1 ELSE 0 END),0)
            FROM ton_kho tk JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh JOIN san_pham sp ON sp.id=tk.id_san_pham
            """+s.sql+" AND cn.trang_thai='HOAT_DONG' AND sp.trang_thai='DANG_DUNG' GROUP BY cn.id,cn.ten_chi_nhanh ORDER BY cn.ten_chi_nhanh,cn.id",
            (r,i)->new TonKhoDong(r.getLong(1),r.getString(2),r.getLong(3),r.getLong(4),r.getLong(5),r.getLong(6),r.getLong(7),r.getLong(8)),s.params());
        var b=branch("tk.id_chi_nhanh",cn);time(b,"b.thoi_gian_tao",k);
        var moves=jdbc.query("""
            SELECT cn.id,cn.ten_chi_nhanh,b.loai_bien_dong,COUNT(*),
              COALESCE(SUM(CASE WHEN b.so_luong_thay_doi>0 THEN b.so_luong_thay_doi ELSE 0 END),0),
              COALESCE(SUM(CASE WHEN b.so_luong_thay_doi<0 THEN -b.so_luong_thay_doi ELSE 0 END),0),
              COALESCE(SUM(b.so_luong_thay_doi),0)
            FROM bien_dong_kho b JOIN ton_kho tk ON tk.id=b.id_ton_kho JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh
            """+b.sql+" GROUP BY cn.id,cn.ten_chi_nhanh,b.loai_bien_dong ORDER BY cn.id,b.loai_bien_dong",
            (r,i)->new BienDongDong(r.getLong(1),r.getString(2),r.getString(3),r.getLong(4),r.getLong(5),r.getLong(6),r.getLong(7)),b.params());
        var d=transfer(cn);time(d,"dc.thoi_gian_tao",k);
        var transfers=jdbc.query("SELECT dc.trang_thai,COUNT(*) FROM phieu_dieu_chuyen dc "+d.sql+" GROUP BY dc.trang_thai ORDER BY dc.trang_thai",
            (r,i)->new DieuChuyenDong(r.getString(1),r.getLong(2)),d.params());
        return new BaoCaoKho(stock,moves,transfers);
    }
    private static String tg(Timestamp t){return t==null?null:t.toLocalDateTime().toString();}
    @GetMapping("/doi-soat")
    public BaoCaoDoiSoat doiSoat(Principal principal,@RequestParam(name="tuNgay",required=false) String tuNgay,
        @RequestParam(name="denNgay",required=false) String denNgay,@RequestParam(name="idChiNhanh",required=false) Long idChiNhanh,
        @RequestParam(name="trangThai",required=false) String trangThai,@RequestParam(name="trang",defaultValue="0") int trang,
        @RequestParam(name="kichThuoc",defaultValue="10") int kichThuoc,@RequestParam(name="sapXep",defaultValue="MOI_NHAT") String sort){
        var n=nguoiDung(principal);quanLy(n);Long cn=chiNhanh(n,idChiNhanh);var k=ky(tuNgay,denNgay);page(trang,kichThuoc);
        DK d=branch("ca.id_chi_nhanh",cn);time(d,"p.thoi_gian_dong",k);d.add("p.trang_thai IN ('CHO_DOI_SOAT','DA_DOI_SOAT')");
        if(trangThai!=null&&!trangThai.isBlank()){if(!List.of("CHO_DOI_SOAT","DA_DOI_SOAT").contains(trangThai))throw loi(HttpStatus.BAD_REQUEST,"Trạng thái không hợp lệ.");d.add("p.trang_thai=?",trangThai);}
        String from="""
            FROM phien_thu_ngan p JOIN phan_cong_ca pc ON pc.id=p.id_phan_cong_ca
            JOIN ca_lam_viec ca ON ca.id=pc.id_ca_lam_viec
            JOIN chi_nhanh cn ON cn.id=ca.id_chi_nhanh
            JOIN tai_khoan nv ON nv.id=pc.id_tai_khoan LEFT JOIN tai_khoan ql ON ql.id=p.id_nguoi_doi_soat
            """;
        var total=jdbc.queryForObject("""
            SELECT COUNT(*),COALESCE(SUM(CASE WHEN p.trang_thai='CHO_DOI_SOAT' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.trang_thai='DA_DOI_SOAT' THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.tien_chenh_lech<>0 THEN 1 ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.tien_chenh_lech<0 THEN -p.tien_chenh_lech ELSE 0 END),0),
            COALESCE(SUM(CASE WHEN p.tien_chenh_lech>0 THEN p.tien_chenh_lech ELSE 0 END),0),
            COALESCE(SUM(p.tien_chenh_lech),0)
            """+from+d.sql,(r,i)->new DoiSoatTong(r.getLong(1),r.getLong(2),r.getLong(3),r.getLong(4),r.getBigDecimal(5),r.getBigDecimal(6),r.getBigDecimal(7)),d.params());
        String order=switch(sort){case "MOI_NHAT" -> "p.thoi_gian_dong DESC,p.id DESC";case "LECH" -> "ABS(p.tien_chenh_lech) DESC,p.id DESC";default -> throw loi(HttpStatus.BAD_REQUEST,"Sắp xếp không hợp lệ.");};
        var rows=jdbc.query("""
            SELECT p.id,ca.ngay_lam_viec,cn.ten_chi_nhanh,nv.ho_ten,p.trang_thai,p.thoi_gian_dong,
            p.tien_du_kien_cuoi_ca,p.tien_thuc_te,p.tien_chenh_lech,ql.ho_ten,p.thoi_gian_doi_soat
            """+from+d.sql+" ORDER BY "+order+" LIMIT ? OFFSET ?",
            (r,i)->new PhienDong(r.getLong(1),r.getString(2),r.getString(3),r.getString(4),r.getString(5),tg(r.getTimestamp(6)),
            r.getBigDecimal(7),r.getBigDecimal(8),r.getBigDecimal(9),r.getString(10),tg(r.getTimestamp(11))),d.params(kichThuoc,(long)trang*kichThuoc));
        return new BaoCaoDoiSoat(total,new Trang<>(rows,total.soPhien(),trang,kichThuoc));
    }
}
