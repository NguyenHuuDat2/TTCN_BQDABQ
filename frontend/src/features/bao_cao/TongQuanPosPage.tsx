import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { ArrowLeftRight, ClipboardCheck, Clock3, RefreshCw, ShoppingCart, Warehouse } from 'lucide-react'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { hienSo, loiTu, ngay, thoiGian, tien } from '../lich_su_ban_hang/LichSuBanHangUI'
import { layTongQuan, type TongQuan } from './baoCaoPosApi'
import { BieuDoDoanhThu, SoLieuBanHang, ThanhToanSummary, tenPT } from './BaoCaoPosUI'

export default function TongQuanPosPage(){
  const [cn,setCn]=useState(''),[data,setData]=useState<TongQuan|null>(null)
  const [loi,setLoi]=useState(''),[dangTai,setDangTai]=useState(true),[refresh,setRefresh]=useState(0)
  useEffect(()=>{
    const c=new AbortController()
    let timer:number|undefined
    setData(null);setDangTai(true)
    async function tai(){
      try{const d=await layTongQuan(cn,c.signal);if(!c.signal.aborted){setData(d);setLoi('')}}
      catch(e){if(!c.signal.aborted)setLoi(loiTu(e))}
      finally{if(!c.signal.aborted){setDangTai(false);timer=window.setTimeout(()=>void tai(),30000)}}
    }
    void tai()
    return()=>{c.abort();if(timer!==undefined)window.clearTimeout(timer)}
  },[cn,refresh])
  const nd=data?.nguoiDung, cash=nd?.vaiTro==='CASHIER'
  const cb=data?.canhBao, phien=data?.phienCaNhan
  const title=nd?.vaiTro==='ADMIN'?'Tổng quan toàn chuỗi':cash?'Tổng quan thu ngân':'Tổng quan chi nhánh'
  const today=data?.homNay.doanhThu??0,yesterday=data?.homQua.doanhThu??0
  const diff=yesterday>0?(today-yesterday)/yesterday*100:null
  const linkNgay=data?'/lich-su-ban-hang?tuNgay='+data.ngay+'&denNgay='+data.ngay+'&trangThai=DA_THANH_TOAN'+(cn?'&idChiNhanh='+cn:''):'/lich-su-ban-hang'
  return <section className="p-3 p-md-4 w-100 text-start">
    <div className="d-flex justify-content-between align-items-start flex-wrap gap-3 mb-4">
      <div><h1 className="h3 fw-bold mb-1">{data?title:'Tổng quan'}</h1><p className="text-secondary mb-0">{nd&&('Xin chào, '+nd.hoTen+(nd.tenChiNhanh?' · '+nd.tenChiNhanh:''))}</p></div>
      <div className="d-flex align-items-center flex-wrap gap-2">
        {nd?.vaiTro==='ADMIN'&&<select className="form-select w-auto" aria-label="Chi nhánh" value={cn} onChange={e=>setCn(e.target.value)}><option value="">Toàn chuỗi</option>{nd.chiNhanh.map(c=><option key={c.id} value={c.id}>{c.ten}</option>)}</select>}
        <button className="btn btn-outline-secondary" disabled={dangTai} onClick={()=>setRefresh(x=>x+1)}><RefreshCw size={16} className="me-1"/> Làm mới</button>
      </div>
    </div>
    {loi&&<CanhBaoLoi noiDung={loi} onDong={()=>setLoi('')}/>}
    {dangTai&&!data?<div className="text-secondary py-4">Đang tải dữ liệu tổng quan…</div>:!data?<div className="alert alert-light border">Không tải được dữ liệu. Hãy thử làm mới.</div>:<>
      <div className="d-flex align-items-center justify-content-between flex-wrap small text-secondary mb-3"><span>Ngày {ngay(data.ngay)}</span><span>Cập nhật {thoiGian(data.capNhat)} · tự tải lại mỗi 30 giây{loi?' · dữ liệu cũ':''}</span></div>
      <SoLieuBanHang data={data.homNay} sub={diff===null?'Hôm qua: '+tien(yesterday):<span className={diff>=0?'text-success':'text-danger'}>{diff>=0?'+':''}{diff.toFixed(1)}% so với hôm qua</span>}/>
      {cash&&<div className="card border-0 shadow-sm mb-3"><div className="card-body d-flex flex-wrap justify-content-between gap-3 align-items-center">
        <div><Clock3 size={20} className="text-primary me-2"/><strong>{phien?'Đang trong phiên #'+phien.idPhien:'Chưa vào phiên thu ngân'}</strong>
          <div className="small text-secondary mt-2">{phien?phien.tenCa+' · '+phien.tenChiNhanh+' · '+(phien.thuNganChinh?'Thu ngân chính':'Hỗ trợ')+' · Vào '+thoiGian(phien.vaoCa):'Xem lịch phân công và quét QR vào ca.'}</div>
          {phien&&<div className="mt-2">Doanh số cá nhân trong phiên: <strong>{tien(phien.doanhSoCaNhan.doanhThu)}</strong> · {hienSo(phien.doanhSoCaNhan.soDon)} đơn</div>}</div>
        <div className="d-flex gap-2 flex-wrap"><Link to="/thu-ngan/ca" className="btn btn-outline-primary">Ca thu ngân</Link>{phien&&<><Link to={'/lich-su-ban-hang?idPhien='+phien.idPhien} className="btn btn-outline-secondary">Hóa đơn trong phiên</Link><Link to="/ban-hang" className="btn btn-primary"><ShoppingCart size={16} className="me-1"/> Bán hàng</Link></>}</div>
      </div></div>}
      {cb&&<div className="row g-3 mb-3">
        {[
          {icon:<ClipboardCheck size={22}/>,title:'Đối soát phiên',main:cb.choDoiSoat+' phiên chờ',sub:cb.lechQuyChuaDoiSoat+' phiên lệch quỹ · '+cb.phienDangMo+' phiên đang mở',path:'/thu-ngan/doi-soat'},
          {icon:<Warehouse size={22}/>,title:'Tồn kho khả dụng',main:cb.sapHet+' mã sắp hết',sub:cb.hetHang+' mã hết hàng (theo chi nhánh)',path:'/ton-kho'},
          {icon:<ArrowLeftRight size={22}/>,title:'Điều chuyển kho',main:cb.dieuChuyenChoDuyet+' phiếu chờ duyệt',sub:cb.dieuChuyenDangVanChuyen+' đang chuyển · '+cb.dieuChuyenChoXuLy+' chờ xử lý',path:'/dieu-chuyen'}
        ].map(x=><div className="col-12 col-lg-4" key={x.title}><Link to={x.path} className="card border-0 shadow-sm h-100 text-decoration-none text-body"><div className="card-body"><div className="d-flex align-items-center gap-2 text-primary mb-3">{x.icon}<strong>{x.title}</strong></div><div className="h5 mb-2">{x.main}</div><div className="small text-secondary">{x.sub}</div></div></Link></div>)}</div>}
      <div className="row g-3 mb-3"><div className="col-12 col-xl-8"><BieuDoDoanhThu rows={data.bayNgay}/></div><div className="col-12 col-xl-4"><ThanhToanSummary data={data.homNay}/></div></div>
      <div className="row g-3">
        <div className="col-12 col-xl-5"><div className="card border-0 shadow-sm h-100"><div className="card-body"><h2 className="h6 fw-bold mb-3">{cash?'Sản phẩm nổi bật hôm nay':nd?.vaiTro==='ADMIN'&&!cn?'Doanh thu theo chi nhánh hôm nay':'Doanh số thu ngân hôm nay'}</h2>
          {data.noiBat.length===0?<p className="small text-secondary">Chưa phát sinh giao dịch hôm nay.</p>:data.noiBat.map((r,i)=><div key={r.khoa+'-'+(r.idChiNhanh??'')} className="d-flex gap-3 align-items-center border-bottom py-3"><div className="rounded-circle bg-light text-secondary d-flex align-items-center justify-content-center" style={{width:32,height:32}}>{i+1}</div><div className="flex-grow-1"><strong>{r.ten}</strong>{r.phu&&<div className="small text-secondary">{r.phu}</div>}<div className="small text-secondary">{hienSo(r.soSanPham)} sản phẩm</div></div><strong>{tien(cash?r.tienHang:r.doanhThu)}</strong></div>)}
          {cash&&<p className="small text-secondary mt-3 mb-0">Giá trị hàng trước giảm giá, không phải doanh thu phân bổ.</p>}
        </div></div></div>
        <div className="col-12 col-xl-7"><div className="card border-0 shadow-sm h-100"><div className="card-header bg-white border-0 pt-3 d-flex align-items-center justify-content-between"><h2 className="h6 fw-bold mb-0">Hóa đơn gần đây</h2><Link to={linkNgay}>Xem lịch sử</Link></div><div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr><th>Hóa đơn</th><th>{cash?'Thanh toán':'Thu ngân / chi nhánh'}</th><th className="text-end">Doanh thu</th></tr></thead><tbody>{data.hoaDonGanDay.map(h=><tr key={h.id}><td><Link className="fw-semibold" to={linkNgay+'&idHoaDon='+h.id}>{h.soHoaDon}</Link><div className="small text-secondary">{thoiGian(h.thoiGian)}</div></td><td>{cash?tenPT(h.phuongThuc):<>{h.tenThuNgan}<div className="small text-secondary">{h.tenChiNhanh}</div></>}</td><td className="text-end text-nowrap fw-semibold">{tien(h.doanhThu)}</td></tr>)}{!data.hoaDonGanDay.length&&<tr><td colSpan={3} className="text-center text-secondary py-4">Chưa có hóa đơn đã thanh toán hôm nay.</td></tr>}</tbody></table></div></div></div>
      </div>
      <div className="text-end mt-3"><Link className="btn btn-outline-primary" to={'/bao-cao?tuNgay='+data.ngay+'&denNgay='+data.ngay+(cn?'&idChiNhanh='+cn:'')}>Xem báo cáo {cash?'cá nhân':'chi tiết'}</Link></div>
    </>}
  </section>
}
