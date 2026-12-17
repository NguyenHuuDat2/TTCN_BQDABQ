import { useEffect, useState } from 'react'
import { Link, useSearchParams } from 'react-router-dom'
import { Download, Filter, RefreshCw } from 'lucide-react'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { DieuHuongTrang, hienSo, homNay, loiTu, ngay, thoiGian, tien } from '../lich_su_ban_hang/LichSuBanHangUI'
import { layBoLocBaoCao, layDoanhSo, layBaoCaoKho, layBaoCaoDoiSoat, type BoLoc, type BaoCaoDoanhSo, type BaoCaoKho, type BaoCaoDoiSoat, type Ky, type Nhom } from './baoCaoPosApi'
import { BangLoc, BieuDoDoanhThu, SoLieuBanHang, ThanhToanSummary, TheSoLieu, taiCsv, tenNhom, tenTrangThai } from './BaoCaoPosUI'
type Tab = 'DOANH_SO'|'KHO'|'DOI_SOAT'
const kyMacDinh=():Ky=>({tuNgay:homNay().slice(0,8)+'01',denNgay:homNay(),idChiNhanh:''})

export default function BaoCaoPosPage(){
  const [params]=useSearchParams()
  const [meta,setMeta]=useState<BoLoc|null>(null),[tab,setTab]=useState<Tab>(()=>params.get('tab')==='DOI_SOAT'?'DOI_SOAT':params.get('tab')==='KHO'?'KHO':'DOANH_SO')
  const docKy=():Ky=>({...kyMacDinh(),tuNgay:params.get('tuNgay')||kyMacDinh().tuNgay,denNgay:params.get('denNgay')||kyMacDinh().denNgay,idChiNhanh:params.get('idChiNhanh')||''})
  const [nhap,setNhap]=useState<Ky>(docKy),[ky,setKy]=useState<Ky>(docKy)
  const [moLoc,setMoLoc]=useState(false),[nhom,setNhom]=useState<Nhom>('NGAY'),[sort,setSort]=useState('MOI_NHAT'),[sortDS,setSortDS]=useState('MOI_NHAT')
  const [trang,setTrang]=useState(0),[size,setSize]=useState(10),[trangThai,setTrangThai]=useState(''),[refresh,setRefresh]=useState(0)
  const [sales,setSales]=useState<BaoCaoDoanhSo|null>(null),[kho,setKho]=useState<BaoCaoKho|null>(null),[ds,setDs]=useState<BaoCaoDoiSoat|null>(null)
  const [loi,setLoi]=useState(''),[dangTai,setDangTai]=useState(true)
  const cash=meta?.vaiTro==='CASHIER'
  useEffect(()=>{const c=new AbortController();layBoLocBaoCao(c.signal).then(m=>{if(!c.signal.aborted){setMeta(m);if(m.vaiTro==='CASHIER')setTab('DOANH_SO')}}).catch(e=>{if(!c.signal.aborted){setLoi(loiTu(e));setDangTai(false)}});return()=>c.abort()},[refresh])
  useEffect(()=>{
    if(!meta)return
    const c=new AbortController();setDangTai(true);setSales(null);setKho(null);setDs(null);setLoi('')
    const req=tab==='DOANH_SO'?layDoanhSo({...ky,nhom,sapXep:sort,trang,kichThuoc:size},c.signal).then(d=>{if(!c.signal.aborted){if(trang>0&&!d.bang.noiDung.length)setTrang(Math.max(0,Math.ceil(d.bang.tongSo/size)-1));else setSales(d)}})
    :tab==='KHO'?layBaoCaoKho(ky,c.signal).then(d=>{if(!c.signal.aborted)setKho(d)})
    :layBaoCaoDoiSoat({...ky,trangThai,sapXep:sortDS,trang,kichThuoc:size},c.signal).then(d=>{if(!c.signal.aborted){if(trang>0&&!d.bang.noiDung.length)setTrang(Math.max(0,Math.ceil(d.bang.tongSo/size)-1));else setDs(d)}})
    req.catch(e=>{if(!c.signal.aborted)setLoi(loiTu(e))}).finally(()=>{if(!c.signal.aborted)setDangTai(false)})
    return()=>c.abort()
  },[meta,ky,tab,nhom,sort,sortDS,trang,size,trangThai])
  function apDung(k:Ky){if(!k.tuNgay||!k.denNgay||k.tuNgay>k.denNgay){setLoi('Vui lòng chọn khoảng ngày hợp lệ.');return}setLoi('');setTrang(0);setNhap(k);setKy({...k})}
  function chuyenTab(t:Tab){setTab(t);setTrang(0)}
  const bang=sales?.bang??ds?.bang
  const sp=nhom==='SAN_PHAM'
  const tieuDe=[{id:'DOANH_SO',ten:'Doanh số'},{id:'KHO',ten:'Tồn kho & điều chuyển'},{id:'DOI_SOAT',ten:'Đối soát phiên'}] as const
  function csvDoanhSo(){if(!sales)return;const h=sp?['Mã','Tên','Chi tiết','Số hóa đơn có sản phẩm','Số lượng','Tiền hàng trước giảm']:['Mã','Tên','Chi tiết','Đơn','Sản phẩm','Tiền hàng','Giảm giá','Doanh thu','Tiền mặt','QR','Khác'];taiCsv('doanh-so-trang-'+(trang+1),h,sales.bang.noiDung.map(r=>sp?[r.khoa,r.ten,r.phu,r.soDon,r.soSanPham,r.tienHang]:[r.khoa,r.ten,r.phu,r.soDon,r.soSanPham,r.tienHang,r.giamGia,r.doanhThu,r.tienMat,r.qr,r.khac]))}
  function csvDoiSoat(){if(ds)taiCsv('doi-soat-trang-'+(trang+1),['Phiên','Ngày ca','Chi nhánh','Thu ngân chính','Trạng thái','Đóng lúc','Dự kiến','Thực tế','Chênh lệch','Người đối soát','Giờ đối soát'],ds.bang.noiDung.map(x=>[x.idPhien,x.ngayLamViec,x.tenChiNhanh,x.tenThuNgan,tenTrangThai[x.trangThai]??x.trangThai,x.thoiGianDong,x.tienDuKien,x.tienThucTe,x.chenhLech,x.nguoiDoiSoat,x.thoiGianDoiSoat]))}
  function href(r:{khoa:string;ten:string;phu:string|null;idChiNhanh:number|null}){
    const p=new URLSearchParams({tuNgay:ky.tuNgay,denNgay:ky.denNgay,trangThai:'DA_THANH_TOAN'})
    if(nhom==='NGAY'){p.set('tuNgay',r.khoa);p.set('denNgay',r.khoa)}
    if(nhom==='NHAN_VIEN')p.set('idThuNgan',r.khoa)
    if(nhom==='PHIEN')p.set('idPhien',r.khoa)
    if(meta?.vaiTro==='ADMIN'&&r.idChiNhanh!==null)p.set('idChiNhanh',String(r.idChiNhanh))
    else if(ky.idChiNhanh)p.set('idChiNhanh',ky.idChiNhanh)
    return '/lich-su-ban-hang?'+p.toString()
  }
  return <section className="w-100 text-start p-3 p-md-4">
    <div className="d-flex justify-content-between align-items-start flex-wrap gap-3 mb-4"><div><h1 className="h3 fw-bold mb-1">{cash?'Báo cáo doanh số cá nhân':'Báo cáo thống kê'}</h1><p className="text-secondary mb-0">{meta?.vaiTro==='ADMIN'?'Toàn chuỗi':cash?'Chỉ giao dịch do bạn lập':meta?.tenChiNhanh??''}</p></div>
      <button className="btn btn-outline-secondary" onClick={()=>setRefresh(n=>n+1)} disabled={dangTai}><RefreshCw size={16} className="me-1"/> Làm mới</button></div>
    {loi&&<CanhBaoLoi noiDung={loi} onDong={()=>setLoi('')}/>}
    {!cash&&meta&&<div className="nav nav-pills gap-2 mb-3">{tieuDe.map(t=><button className={'nav-link '+(tab===t.id?'active':'text-secondary bg-white border')} key={t.id} onClick={()=>chuyenTab(t.id)}>{t.ten}</button>)}</div>}
    <div className="card shadow-sm border-0 mb-3"><div className="card-body">
      <div className="d-flex justify-content-between flex-wrap align-items-center gap-2"><div><strong>{ngay(ky.tuNgay)} – {ngay(ky.denNgay)}{meta?.vaiTro==='ADMIN'?' · '+(meta.chiNhanh.find(c=>String(c.id)===ky.idChiNhanh)?.ten??'Toàn chuỗi'):''}</strong><div className="small text-secondary">{tab==='KHO'?'Biến động trong kỳ · tồn kho tại thời điểm hiện tại':tab==='DOI_SOAT'?'Theo thời điểm đóng phiên':'Theo thời điểm lập hóa đơn đã thanh toán'}</div></div><div className="d-flex gap-2 flex-wrap">
        <button className="btn btn-outline-secondary" onClick={()=>apDung({...ky,tuNgay:homNay(),denNgay:homNay()})}>Hôm nay</button><button className="btn btn-outline-secondary" onClick={()=>apDung({...kyMacDinh(),idChiNhanh:ky.idChiNhanh})}>Tháng này</button>
        <button className={'btn '+(moLoc?'btn-primary':'btn-outline-primary')} onClick={()=>setMoLoc(v=>!v)}><Filter size={16}/> {moLoc?'Thu gọn':'Bộ lọc'}</button>
      </div></div>
      {moLoc&&<div className="row g-3 align-items-end mt-1"><div className="col-sm-6 col-lg-3"><label className="form-label">Từ ngày</label><input type="date" className="form-control" value={nhap.tuNgay} onChange={e=>setNhap({...nhap,tuNgay:e.target.value})}/></div><div className="col-sm-6 col-lg-3"><label className="form-label">Đến ngày</label><input type="date" className="form-control" value={nhap.denNgay} onChange={e=>setNhap({...nhap,denNgay:e.target.value})}/></div>
        {meta?.vaiTro==='ADMIN'&&<div className="col-sm-6 col-lg-3"><label className="form-label">Chi nhánh</label><select className="form-select" value={nhap.idChiNhanh} onChange={e=>setNhap({...nhap,idChiNhanh:e.target.value})}><option value="">Toàn chuỗi</option>{meta.chiNhanh.map(c=><option key={c.id} value={c.id}>{c.ten}</option>)}</select></div>}
        <div className="col-auto"><button className="btn btn-primary" onClick={()=>apDung(nhap)}>Áp dụng</button></div></div>}
    </div></div>
    {tab==='DOANH_SO'&&<div className="d-flex align-items-center flex-wrap gap-2 mb-3"><label className="text-secondary">Nhóm:</label><select className="form-select w-auto" value={nhom} onChange={e=>{setNhom(e.target.value as Nhom);setTrang(0)}}>{Object.entries(tenNhom).filter(([k])=>!cash||['NGAY','PHIEN','SAN_PHAM'].includes(k)).map(([k,v])=><option key={k} value={k}>{v}</option>)}</select><select aria-label="Sắp xếp" className="form-select w-auto" value={sort} onChange={e=>{setSort(e.target.value);setTrang(0)}}><option value="MOI_NHAT">{nhom==='NGAY'?'Ngày mới nhất':'Mã giảm dần'}</option><option value="DOANH_THU">{sp?'Tiền hàng cao nhất':'Doanh thu cao nhất'}</option><option value="SO_LUONG">Số lượng cao nhất</option><option value="TEN">Tên A–Z</option></select></div>}
    {tab==='DOI_SOAT'&&<div className="d-flex gap-2 flex-wrap mb-3"><select className="form-select w-auto" aria-label="Trạng thái" value={trangThai} onChange={e=>{setTrangThai(e.target.value);setTrang(0)}}><option value="">Tất cả phiên đã đóng</option><option value="CHO_DOI_SOAT">Chờ đối soát</option><option value="DA_DOI_SOAT">Đã đối soát</option></select><select className="form-select w-auto" aria-label="Sắp xếp phiên" value={sortDS} onChange={e=>{setSortDS(e.target.value);setTrang(0)}}><option value="MOI_NHAT">Đóng mới nhất</option><option value="LECH">Chênh lệch lớn nhất</option></select></div>}
    {dangTai?<div className="text-center text-secondary py-5">Đang tải báo cáo…</div>:<>
      {tab==='DOANH_SO'&&sales&&<>
        <SoLieuBanHang data={sales.tongHop}/>
        <div className="row g-3 mb-3"><div className="col-xl-8"><BieuDoDoanhThu rows={sales.theoNgay}/></div><div className="col-xl-4"><ThanhToanSummary data={sales.tongHop}/></div></div>
        <div className="card border-0 shadow-sm"><div className="card-header bg-white border-0 d-flex justify-content-between align-items-center py-3"><h2 className="h6 fw-bold mb-0">Chi tiết {tenNhom[nhom].toLowerCase()}</h2><button className="btn btn-outline-primary btn-sm" onClick={csvDoanhSo} disabled={!sales.bang.noiDung.length}><Download size={16}/> CSV trang này</button></div>
          {sp&&<div className="px-3 pb-2 small text-secondary">Giá trị sản phẩm trước giảm giá; chưa phân bổ giảm giá hóa đơn cho từng sản phẩm. Số đơn là số hóa đơn có sản phẩm đó.</div>}
          <div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr><th>{tenNhom[nhom]}</th><th className="text-end">Số đơn</th><th className="text-end">Số lượng</th><th className="text-end">Tiền hàng</th>{!sp&&<><th className="text-end">Giảm giá</th><th className="text-end">Doanh thu</th><th className="text-end">Tiền mặt</th><th className="text-end">QR</th><th/></>}</tr></thead>
            <tbody>{sales.bang.noiDung.map(r=><tr key={r.khoa+'-'+(r.idChiNhanh??'')}><td><strong>{nhom==='NGAY'?ngay(r.ten):nhom==='PHIEN'?'#'+r.khoa+' · '+r.ten:r.ten}</strong>{r.phu&&<div className="small text-secondary">{r.phu}</div>}</td><td className="text-end">{hienSo(r.soDon)}</td><td className="text-end">{hienSo(r.soSanPham)}</td><td className="text-end text-nowrap">{tien(r.tienHang)}</td>{!sp&&<><td className="text-end text-nowrap">{tien(r.giamGia)}</td><td className="text-end fw-bold text-nowrap">{tien(r.doanhThu)}</td><td className="text-end text-nowrap">{tien(r.tienMat)}</td><td className="text-end text-nowrap">{tien(r.qr)}</td><td><Link to={href(r)} className="btn btn-sm btn-outline-primary text-nowrap">Hóa đơn</Link></td></>}</tr>)}{!sales.bang.noiDung.length&&<tr><td colSpan={sp?4:9} className="text-center text-secondary py-4">Không có giao dịch đã thanh toán trong kỳ.</td></tr>}</tbody></table></div>
          <DieuHuongTrang trang={trang} kichThuoc={size} tongSo={sales.bang.tongSo} onTrang={setTrang} onKichThuoc={n=>{setSize(n);setTrang(0)}}/>
        </div></>}
      {tab==='KHO'&&kho&&<>
        <TheSoLieu cards={[{label:'Tồn hiện có',value:hienSo(kho.tonHienTai.reduce((s,r)=>s+r.tonHienCo,0))},{label:'Đã giữ để điều chuyển',value:hienSo(kho.tonHienTai.reduce((s,r)=>s+r.daGiu,0))},{label:'Tồn khả dụng',value:hienSo(kho.tonHienTai.reduce((s,r)=>s+r.khaDung,0))},{label:'Mã hàng hết khả dụng',value:hienSo(kho.tonHienTai.reduce((s,r)=>s+r.hetHang,0))}]}/>
        <h2 className="h6 fw-bold mt-4">Tồn kho hiện tại theo chi nhánh</h2><p className="small text-secondary">Chỉ mã hàng và chi nhánh đang hoạt động. Không phải tồn kho lịch sử cuối kỳ.</p>
        <BangLoc rows={kho.tonHienTai} columns={['Chi nhánh','Mã hàng','Hiện có','Đã giữ','Khả dụng','Sắp hết','Hết']} keyRow={r=>String(r.idChiNhanh)} render={r=><><td>{r.tenChiNhanh}</td><td>{hienSo(r.maHang)}</td><td>{hienSo(r.tonHienCo)}</td><td>{hienSo(r.daGiu)}</td><td className="fw-bold">{hienSo(r.khaDung)}</td><td className="text-warning">{r.sapHet}</td><td className="text-danger">{r.hetHang}</td></>}/>
        <div className="d-flex justify-content-between align-items-center mt-4 mb-2"><h2 className="h6 fw-bold mb-0">Biến động kho trong kỳ</h2><button className="btn btn-sm btn-outline-primary" disabled={!kho.bienDong.length} onClick={()=>taiCsv('bien-dong-kho',['Chi nhánh','Loại','Số lần','Tăng','Giảm','Ròng'],kho.bienDong.map(r=>[r.tenChiNhanh,r.loai,r.soLan,r.tang,r.giam,r.rong]))}><Download size={16}/> CSV</button></div>
        <BangLoc rows={kho.bienDong} columns={['Chi nhánh','Nghiệp vụ','Số lần','Tăng','Giảm','Ròng']} keyRow={r=>r.idChiNhanh+'-'+r.loai} render={r=><><td>{r.tenChiNhanh}</td><td>{({NHAP_KHO:'Nhập kho',BAN_HANG:'Bán hàng',XUAT_DIEU_CHUYEN:'Xuất điều chuyển',NHAN_DIEU_CHUYEN:'Nhận điều chuyển',DIEU_CHINH:'Điều chỉnh'} as Record<string,string>)[r.loai]??r.loai.replace(/_/g,' ')}</td><td>{hienSo(r.soLan)}</td><td className="text-success">+{hienSo(r.tang)}</td><td className="text-danger">−{hienSo(r.giam)}</td><td>{hienSo(r.rong)}</td></>}/>
        <h2 className="h6 fw-bold mt-4">Phiếu điều chuyển tạo trong kỳ (trạng thái hiện tại)</h2>
        <BangLoc rows={kho.dieuChuyen} columns={['Trạng thái','Số phiếu']} keyRow={r=>r.trangThai} render={r=><><td>{tenTrangThai[r.trangThai]??r.trangThai}</td><td>{hienSo(r.soPhieu)}</td></>}/>
      </>}
      {tab==='DOI_SOAT'&&ds&&<>
        <TheSoLieu cards={[{label:'Phiên đã đóng',value:ds.tongHop.soPhien,sub:ds.tongHop.choDoiSoat+' chờ · '+ds.tongHop.daDoiSoat+' đã đối soát'},{label:'Phiên lệch quỹ',value:ds.tongHop.soPhienLech},{label:'Tổng thiếu',value:tien(ds.tongHop.tongThieu)},{label:'Tổng thừa',value:tien(ds.tongHop.tongThua)}]}/>
        <div className="card border-0 shadow-sm"><div className="card-header bg-white border-0 d-flex justify-content-between flex-wrap align-items-center py-3"><h2 className="h6 fw-bold mb-0">Chênh lệch ròng: {tien(ds.tongHop.chenhLechRong)}</h2><button className="btn btn-sm btn-outline-primary" disabled={!ds.bang.noiDung.length} onClick={csvDoiSoat}><Download size={16}/> CSV trang này</button></div><div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr><th>Phiên / chi nhánh</th><th>Đóng lúc</th><th>Trạng thái</th><th className="text-end">Dự kiến</th><th className="text-end">Thực tế</th><th className="text-end">Chênh lệch</th><th>Người đối soát</th><th/></tr></thead><tbody>
          {ds.bang.noiDung.map(r=><tr key={r.idPhien}><td><strong>#{r.idPhien} · {r.tenThuNgan}</strong><div className="small text-secondary">{r.tenChiNhanh}</div></td><td>{thoiGian(r.thoiGianDong)}</td><td><span className={'badge '+(r.trangThai==='DA_DOI_SOAT'?'text-bg-success':'text-bg-warning')}>{tenTrangThai[r.trangThai]}</span></td><td className="text-end text-nowrap">{tien(r.tienDuKien)}</td><td className="text-end text-nowrap">{tien(r.tienThucTe)}</td><td className={'text-end text-nowrap fw-bold '+(r.chenhLech===0?'text-success':'text-danger')}>{tien(r.chenhLech)}</td><td>{r.nguoiDoiSoat??'—'}<div className="small text-secondary">{thoiGian(r.thoiGianDoiSoat)}</div></td><td><Link className="btn btn-sm btn-outline-primary text-nowrap" to={'/thu-ngan/doi-soat?idPhien='+r.idPhien+'&trangThai='+r.trangThai}>Chi tiết</Link></td></tr>)}
          {!ds.bang.noiDung.length&&<tr><td colSpan={8} className="text-center text-secondary py-4">Chưa có phiên đã đóng trong kỳ.</td></tr>}</tbody></table></div>
        <DieuHuongTrang trang={trang} kichThuoc={size} tongSo={ds.bang.tongSo} onTrang={setTrang} onKichThuoc={n=>{setSize(n);setTrang(0)}}/></div>
      </>}
      {!bang&&!kho&&<div className="text-secondary text-center p-4">Chưa tải được dữ liệu báo cáo.</div>}
    </>}
  </section>
}
