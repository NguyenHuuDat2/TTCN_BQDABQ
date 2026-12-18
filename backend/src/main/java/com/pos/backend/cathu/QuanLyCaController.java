package com.pos.backend.cathu;

import java.security.Principal;
import java.sql.Date;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeParseException;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/quan-ly-ca")
public class QuanLyCaController {
    private final JdbcTemplate jdbc;

    public QuanLyCaController(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    private record QuanLy(long id, long idChiNhanh) {}
    private record Ca(long id, LocalDate ngay, String loai, String ten, LocalDateTime batDau,
                      LocalDateTime ketThuc, String trangThai) {}
    private record PhanCong(long id, long idNhanVien, boolean coPhien, boolean chinh) {}
    public record NhanVienResponse(long id, String hoTen, String tenDangNhap, String maQr) {}
    public record PhanCongResponse(long idPhanCongCa, long idTaiKhoanThuNgan,
            String tenThuNgan, String tenDangNhapThuNgan, boolean coPhien,
            boolean dangMo, boolean laThuNganChinh, String trangThaiChamCong, String thoiGianVao, String thoiGianRa, String maQr) {}
    public record CaLamViecResponse(long idCaLamViec, String ngayLamViec,
            String loaiCa, String tenCa, String gioBatDau, String gioKetThuc,
            boolean quaDem, String trangThai, boolean coTheSuaLich,
            boolean coThePhanCong, String trangThaiPhien, List<PhanCongResponse> nhanVien) {}
    public record PhanCongRequest(Long idCaLamViec, String ngayLamViec,
            String tenCa, String gioBatDau, String gioKetThuc,
            List<Long> idTaiKhoanThuNgans, Long idThuNganChinh, Boolean moNgay, Integer thoiLuongPhut) {}

    @GetMapping("/nhan-vien")
    public List<NhanVienResponse> layDanhSachNhanVien(Principal principal) {
        QuanLy q = layQuanLy(principal);
        return jdbc.query("""
                SELECT tk.id, tk.ho_ten, tk.ten_dang_nhap, tk.ma_qr_nhan_vien
                FROM tai_khoan tk JOIN vai_tro vt ON vt.id=tk.id_vai_tro
                WHERE tk.id_chi_nhanh=? AND tk.trang_thai='HOAT_DONG'
                  AND vt.ma_vai_tro='CASHIER' AND vt.trang_thai='DANG_DUNG'
                ORDER BY tk.ho_ten, tk.id
                """, (rs,i)->new NhanVienResponse(rs.getLong(1),rs.getString(2),rs.getString(3),rs.getString(4)), q.idChiNhanh());
    }

    @GetMapping
    public List<CaLamViecResponse> layDanhSachCa(@RequestParam(required=false) String ngay,
                                               Principal principal) {
        QuanLy q=layQuanLy(principal);
        LocalDate d=(ngay==null || ngay.isBlank()) ? bayGio().toLocalDate() : docNgay(ngay);
        LocalDateTime now=bayGio();
        List<Ca> ds=jdbc.query("""
                SELECT id, ngay_lam_viec, loai_ca, COALESCE(ten_ca,loai_ca) AS ten,
                    gio_bat_dau, gio_ket_thuc, trang_thai
                FROM ca_lam_viec WHERE id_chi_nhanh=? AND ngay_lam_viec=?
                ORDER BY gio_bat_dau,id
                """, (rs,i)->docCa(rs),q.idChiNhanh(),Date.valueOf(d));
        return ds.stream().map(c->docResponse(c,now)).toList();
    }

    private Ca docCa(java.sql.ResultSet rs) throws java.sql.SQLException {
        return new Ca(rs.getLong("id"),rs.getDate("ngay_lam_viec").toLocalDate(),
                rs.getString("loai_ca"),rs.getString("ten"),rs.getTimestamp("gio_bat_dau").toLocalDateTime(),
                rs.getTimestamp("gio_ket_thuc").toLocalDateTime(),rs.getString("trang_thai"));
    }

    private CaLamViecResponse docResponse(Ca ca, LocalDateTime now) {
        List<PhanCongResponse> ds=jdbc.query("""
                SELECT pc.id, tk.id AS id_nv, tk.ho_ten, tk.ten_dang_nhap,
                    pc.la_thu_ngan_chinh, tk.ma_qr_nhan_vien,
                    cc.id AS id_cc, cc.thoi_gian_ra IS NULL AND cc.id IS NOT NULL AS dang_mo,
                    DATE_FORMAT(cc.thoi_gian_vao,'%d/%m/%Y %H:%i:%s') AS tg_vao,
                    DATE_FORMAT(cc.thoi_gian_ra,'%d/%m/%Y %H:%i:%s') AS tg_ra
                FROM phan_cong_ca pc JOIN tai_khoan tk ON tk.id=pc.id_tai_khoan
                LEFT JOIN cham_cong_ca cc ON cc.id_phan_cong_ca=pc.id
                WHERE pc.id_ca_lam_viec=? AND pc.nhiem_vu='THU_NGAN'
                ORDER BY pc.la_thu_ngan_chinh DESC,tk.ho_ten,pc.id
                """,(rs,i)->new PhanCongResponse(rs.getLong("id"),rs.getLong("id_nv"),
                    rs.getString("ho_ten"),rs.getString("ten_dang_nhap"),
                    rs.getObject("id_cc")!=null,rs.getBoolean("dang_mo"),rs.getBoolean("la_thu_ngan_chinh"),
                    rs.getObject("id_cc")==null?"CHUA_VAO":rs.getBoolean("dang_mo")?"DANG_LAM":"DA_RA",
                    rs.getString("tg_vao"),rs.getString("tg_ra"),rs.getString("ma_qr_nhan_vien")),ca.id());
        String phien=jdbc.query("""
                SELECT p.trang_thai FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id=p.id_phan_cong_ca
                WHERE pc.id_ca_lam_viec=? ORDER BY p.id DESC
                """,
                (rs,i)->rs.getString(1),ca.id()).stream().findFirst().orElse("CHUA_MO");
        boolean coPhien=!"CHUA_MO".equals(phien);
        boolean daDong=coPhien && !"DANG_MO".equals(phien);
        boolean hetGio=!now.isBefore(ca.ketThuc()) || "KET_THUC".equals(ca.trangThai()) || daDong;
        String tt=daDong?"KET_THUC":"DANG_MO".equals(phien)?"DANG_DIEN_RA":hetGio?"KET_THUC":now.isBefore(ca.batDau())?"DU_KIEN":"DANG_DIEN_RA";
        return new CaLamViecResponse(ca.id(),ca.ngay().toString(),ca.loai(),ca.ten(),
                ca.batDau().toLocalTime().toString(),ca.ketThuc().toLocalTime().toString(),
                !ca.batDau().toLocalDate().equals(ca.ketThuc().toLocalDate()),tt,
                !hetGio && !coPhien && now.isBefore(ca.batDau()),!hetGio,phien,ds);
    }

    private int soPhienCa(long idCa) {
        Integer n=jdbc.queryForObject("""
                SELECT COUNT(*) FROM phien_thu_ngan p
                JOIN phan_cong_ca pc ON pc.id=p.id_phan_cong_ca
                WHERE pc.id_ca_lam_viec=?
                """,Integer.class,idCa);
        return n==null?0:n;
    }

    // Dùng chung endpoint cũ, nhưng request nhận danh sách nhân viên thay vì một nhân viên.
    @PostMapping("/phan-cong")
    @Transactional(isolation = Isolation.READ_COMMITTED)
    public CaLamViecResponse luu(@RequestBody PhanCongRequest r,Principal principal) {
        if(r==null || r.idTaiKhoanThuNgans()==null || r.idTaiKhoanThuNgans().size()>100)
            throw loi(HttpStatus.BAD_REQUEST,"Danh sách phân công không hợp lệ.");
        QuanLy q=layQuanLy(principal);
        khoaChiNhanh(q.idChiNhanh());
        LocalDateTime now=bayGio();
        boolean moNgay=Boolean.TRUE.equals(r.moNgay());
        if(moNgay && r.idCaLamViec()!=null)
            throw loi(HttpStatus.BAD_REQUEST,"Ca tự do mở ngay phải là ca mới, không mở lại ca cũ.");
        String ten=r.tenCa()==null?"":r.tenCa().strip();
        if(ten.isEmpty() || ten.length()>100) throw loi(HttpStatus.BAD_REQUEST,"Tên ca phải từ 1 đến 100 ký tự.");
        LocalDate ngay;
        LocalDateTime start,end;
        if(moNgay) {
            Integer phut=r.thoiLuongPhut();
            if(phut==null || phut<15 || phut>720)
                throw loi(HttpStatus.BAD_REQUEST,"Thời lượng ca tự do phải từ 15 phút đến 12 giờ.");
            // Cùng nguồn thời gian với API mở phiên/QR; bỏ qua ngày giờ do trình duyệt gửi.
            start=now.withSecond(0).withNano(0);
            ngay=start.toLocalDate();
            end=start.plusMinutes(phut);
        } else {
            ngay=docNgay(r.ngayLamViec());
            LocalTime bd=docGio(r.gioBatDau()), kt=docGio(r.gioKetThuc());
            if(bd.equals(kt)) throw loi(HttpStatus.BAD_REQUEST,"Giờ bắt đầu và kết thúc phải khác nhau.");
            start=ngay.atTime(bd);
            end=ngay.atTime(kt);
            if(kt.isBefore(bd)) end=end.plusDays(1);
        }
        if(!end.isAfter(now)) throw loi(HttpStatus.CONFLICT,"Không thể phân công vào ca đã kết thúc.");
        if(r.idCaLamViec()==null && ngay.isBefore(now.toLocalDate()))
            throw loi(HttpStatus.BAD_REQUEST,"Không tạo ca mới cho ngày đã qua.");
        Set<Long> moi=new HashSet<>(r.idTaiKhoanThuNgans());
        if(moi.contains(null) || moi.stream().anyMatch(id->id<=0))
            throw loi(HttpStatus.BAD_REQUEST,"Nhân viên không hợp lệ.");
        if(moi.size()!=r.idTaiKhoanThuNgans().size()) throw loi(HttpStatus.BAD_REQUEST,"Nhân viên bị trùng.");
        if(r.idThuNganChinh()==null || !moi.contains(r.idThuNganChinh()))
            throw loi(HttpStatus.BAD_REQUEST,"Phải chọn đúng một thu ngân chính trong danh sách.");
        long idCa;
        Ca ca=null;
        if(r.idCaLamViec()!=null) {
            ca=timCa(r.idCaLamViec(),q.idChiNhanh());
            if("KET_THUC".equals(ca.trangThai()) || !ca.ketThuc().isAfter(now))
                throw loi(HttpStatus.CONFLICT,"Ca đã kết thúc.");
            boolean doiLich=!ca.ngay().equals(ngay)||!ca.ten().equals(ten)
                    || !ca.batDau().equals(start)||!ca.ketThuc().equals(end);
            if(doiLich && (!now.isBefore(ca.batDau()) || soPhienCa(ca.id())>0))
                throw loi(HttpStatus.CONFLICT,"Ca đã bắt đầu hoặc phát sinh phiên; không thay đổi khung giờ.");
            idCa=ca.id();
        } else {
            idCa=0;
        }
        List<PhanCong> cu=idCa==0?List.of():jdbc.query("""
                SELECT pc.id, pc.id_tai_khoan,
                    EXISTS(SELECT 1 FROM cham_cong_ca cc WHERE cc.id_phan_cong_ca=pc.id) AS co_phien,pc.la_thu_ngan_chinh
                FROM phan_cong_ca pc WHERE pc.id_ca_lam_viec=? AND pc.nhiem_vu='THU_NGAN'
                """,(rs,i)->new PhanCong(rs.getLong(1),rs.getLong(2),rs.getBoolean(3),rs.getBoolean(4)),idCa);
        boolean daMo=idCa!=0 && soPhienCa(idCa)>0;
        if(daMo && cu.stream().noneMatch(pc->pc.chinh() && pc.idNhanVien()==r.idThuNganChinh()))
            throw loi(HttpStatus.CONFLICT,"Không đổi thu ngân chính sau khi mở phiên.");
        Set<Long> daCo=new HashSet<>();
        for(PhanCong pc:cu) {
            daCo.add(pc.idNhanVien());
            if(pc.coPhien() && !moi.contains(pc.idNhanVien()))
                throw loi(HttpStatus.CONFLICT,"Không thể bỏ nhân viên đã chấm công.");
        }
        // Ca thuộc chi nhánh đang được khóa nên các cập nhật cùng chi nhánh/mở phiên được tuần tự.
        for(Long id:moi.stream().sorted().toList()) {
            if(!daCo.contains(id) && !nhanVienHopLe(id,q.idChiNhanh()))
                throw loi(HttpStatus.BAD_REQUEST,"Có thu ngân không hoạt động hoặc không thuộc chi nhánh.");
            if(moNgay) {
                Integer dangCa=jdbc.queryForObject("""
                        SELECT COUNT(*) FROM cham_cong_ca cc
                        JOIN phan_cong_ca pc ON pc.id=cc.id_phan_cong_ca
                        JOIN phien_thu_ngan p ON p.id=cc.id_phien_thu_ngan
                        WHERE pc.id_tai_khoan=? AND cc.thoi_gian_ra IS NULL
                          AND p.trang_thai='DANG_MO' AND p.thoi_gian_dong IS NULL
                        """,Integer.class,id);
                if(dangCa!=null && dangCa>0)
                    throw loi(HttpStatus.CONFLICT,"Nhân viên #"+id+" đang trong một phiên khác; phải ra ca hoặc đóng phiên trước.");
            }
            Integer n=jdbc.queryForObject("""
                    SELECT COUNT(*) FROM phan_cong_ca pc JOIN ca_lam_viec c ON c.id=pc.id_ca_lam_viec
                    WHERE pc.id_tai_khoan=? AND pc.nhiem_vu='THU_NGAN' AND c.id<>?
                      AND c.trang_thai<>'KET_THUC' AND c.gio_bat_dau<? AND c.gio_ket_thuc>?
                    """,Integer.class,id,idCa,Timestamp.valueOf(end),Timestamp.valueOf(start));
            if(n!=null && n>0) throw loi(HttpStatus.CONFLICT,"Nhân viên #"+id+" đã có lịch bị trùng giờ.");
        }
        Integer trung=jdbc.queryForObject("""
                SELECT COUNT(*) FROM ca_lam_viec WHERE id_chi_nhanh=? AND id<>?
                  AND ngay_lam_viec=? AND COALESCE(ten_ca,loai_ca)=? AND gio_bat_dau=? AND gio_ket_thuc=?
                """,Integer.class,q.idChiNhanh(),idCa,Date.valueOf(ngay),ten,Timestamp.valueOf(start),Timestamp.valueOf(end));
        if(trung!=null && trung>0) throw loi(HttpStatus.CONFLICT,"Ca này đã được tạo.");
        if(idCa==0) {
            jdbc.update("""
                    INSERT INTO ca_lam_viec(id_chi_nhanh,ngay_lam_viec,loai_ca,ten_ca,gio_bat_dau,gio_ket_thuc,trang_thai)
                    VALUES(?,?,?,?,?,?,'DU_KIEN')
                    """,q.idChiNhanh(),Date.valueOf(ngay),moNgay?"TU_DO":"TUY_CHINH",ten,Timestamp.valueOf(start),Timestamp.valueOf(end));
            idCa=jdbc.queryForObject("SELECT LAST_INSERT_ID()",Long.class);
        } else {
            jdbc.update("UPDATE ca_lam_viec SET ngay_lam_viec=?,ten_ca=?,gio_bat_dau=?,gio_ket_thuc=? WHERE id=?",
                    Date.valueOf(ngay),ten,Timestamp.valueOf(start),Timestamp.valueOf(end),idCa);
        }
        for(PhanCong pc:cu) if(!moi.contains(pc.idNhanVien()))
            jdbc.update("DELETE FROM phan_cong_ca WHERE id=?",pc.id());
        if(!daMo) jdbc.update("UPDATE phan_cong_ca SET la_thu_ngan_chinh=0 WHERE id_ca_lam_viec=?",idCa);
        for(Long id:moi) {
            if(!daCo.contains(id)) jdbc.update("INSERT INTO phan_cong_ca(id_ca_lam_viec,id_tai_khoan,nhiem_vu,la_thu_ngan_chinh) VALUES(?,?,'THU_NGAN',0)",idCa,id);
            jdbc.update("UPDATE tai_khoan SET ma_qr_nhan_vien=? WHERE id=? AND ma_qr_nhan_vien IS NULL",
                    "NV-"+UUID.randomUUID(),id);
        }
        if(!daMo) jdbc.update("UPDATE phan_cong_ca SET la_thu_ngan_chinh=1 WHERE id_ca_lam_viec=? AND id_tai_khoan=?",idCa,r.idThuNganChinh());
        if(moNgay) {
            jdbc.update("""
                    INSERT INTO lich_su_thao_tac(id_tai_khoan,loai_thao_tac,doi_tuong_tac_dong,
                        id_doi_tuong,noi_dung_thay_doi,thoi_gian_tao)
                    VALUES(?,'TAO_CA_TU_DO','ca_lam_viec',?,?,NOW())
                    """,q.id(),idCa,"Ca tự do: "+ten+"; bắt đầu "+start+"; kết thúc "+end
                            +"; thu ngân chính #"+r.idThuNganChinh()+"; nhân viên "+moi.stream().sorted().toList());
        }
        return docResponse(timCa(idCa,q.idChiNhanh()),now);
    }

    private Ca timCa(long id,long cn) {
        return jdbc.query("""
                SELECT id,ngay_lam_viec,loai_ca,COALESCE(ten_ca,loai_ca) AS ten,gio_bat_dau,gio_ket_thuc,trang_thai
                FROM ca_lam_viec WHERE id=? AND id_chi_nhanh=?
                """,(rs,i)->docCa(rs),id,cn).stream().findFirst().orElseThrow(()->loi(HttpStatus.NOT_FOUND,"Không tìm thấy ca."));
    }

    private boolean nhanVienHopLe(long id,long cn) {
        Integer n=jdbc.queryForObject("""
                SELECT COUNT(*) FROM tai_khoan tk JOIN vai_tro vt ON vt.id=tk.id_vai_tro
                WHERE tk.id=? AND tk.id_chi_nhanh=? AND tk.trang_thai='HOAT_DONG'
                AND vt.ma_vai_tro='CASHIER' AND vt.trang_thai='DANG_DUNG'
                """,Integer.class,id,cn);
        return n!=null && n==1;
    }

    private QuanLy layQuanLy(Principal p) {
        if(p==null) throw loi(HttpStatus.UNAUTHORIZED,"Chưa đăng nhập.");
        return jdbc.query("""
                SELECT tk.id,tk.id_chi_nhanh FROM tai_khoan tk
                JOIN vai_tro vt ON vt.id=tk.id_vai_tro JOIN chi_nhanh cn ON cn.id=tk.id_chi_nhanh
                WHERE tk.ten_dang_nhap=? AND tk.trang_thai='HOAT_DONG' AND cn.trang_thai='HOAT_DONG'
                  AND vt.ma_vai_tro='MANAGER' AND vt.trang_thai='DANG_DUNG'
                """,(rs,i)->new QuanLy(rs.getLong(1),rs.getLong(2)),p.getName()).stream().findFirst()
                .orElseThrow(()->loi(HttpStatus.FORBIDDEN,"Chức năng dành cho cửa hàng trưởng chi nhánh hoạt động."));
    }

    private void khoaChiNhanh(long cn) {
        if(jdbc.query("SELECT id FROM chi_nhanh WHERE id=? AND trang_thai='HOAT_DONG' FOR UPDATE",
                (rs,i)->rs.getLong(1),cn).isEmpty())
            throw loi(HttpStatus.FORBIDDEN,"Chi nhánh không hoạt động.");
    }

    private LocalDateTime bayGio(){
        return jdbc.queryForObject("SELECT NOW()",(rs,i)->rs.getTimestamp(1).toLocalDateTime());
    }
    private LocalDate docNgay(String s){
        try{return LocalDate.parse(s==null?"":s);}catch(DateTimeParseException e){throw loi(HttpStatus.BAD_REQUEST,"Ngày không hợp lệ.");}
    }
    private LocalTime docGio(String s){
        try{return LocalTime.parse(s==null?"":s).withSecond(0).withNano(0);}catch(DateTimeParseException e){throw loi(HttpStatus.BAD_REQUEST,"Giờ không hợp lệ.");}
    }
    private ResponseStatusException loi(HttpStatus s,String msg){return new ResponseStatusException(s,msg);}
}
