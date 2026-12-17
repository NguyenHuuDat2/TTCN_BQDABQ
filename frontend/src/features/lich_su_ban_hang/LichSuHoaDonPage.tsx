import { useEffect, useRef, useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { Eye, Filter, Printer, RefreshCw, Search, X } from 'lucide-react'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { layBoLoc, layHoaDon, layChiTietHoaDon, type BoLoc, type ChiTietHoaDon, type HoaDon, type LichSu, type LocHoaDon } from './lichSuBanHangApi'
import { DieuHuongTrang, TongHopBanHang, hienSo, homNay, loiTu, thoiGian, tien } from './LichSuBanHangUI'

const macDinh: LocHoaDon = { tuNgay: '', denNgay: '', tuKhoa: '', idChiNhanh: '', idThuNgan: '', idPhien: '', phuongThuc: '', trangThai: '', trang: 0, kichThuoc: 10, sapXep: 'MOI_NHAT' }
const daTT = (h: HoaDon) => h.trangThai === 'DA_THANH_TOAN' && h.trangThaiThanhToan === 'DA_XAC_NHAN'
const tenPT = (v: string | null) => v === 'TIEN_MAT' ? 'Tiền mặt' : v === 'QR' ? 'QR' : v ?? '—'
const nhanTT = (h: HoaDon) => daTT(h) ? 'Đã thanh toán' : h.trangThai === 'DA_HUY' ? 'Đã hủy' : 'Chưa hoàn tất'
export default function LichSuHoaDonPage() {
  const [params] = useSearchParams()
  const [loc, setLoc] = useState<LocHoaDon>(() => ({ ...macDinh, tuKhoa: params.get('tuKhoa') ?? '', idChiNhanh: params.get('idChiNhanh') ?? '', trangThai: params.get('trangThai') ?? '', idThuNgan: params.get('idThuNgan') ?? '', idPhien: params.get('idPhien') ?? '', tuNgay: params.get('tuNgay') ?? '', denNgay: params.get('denNgay') ?? '' }))
  const [tuKhoa, setTuKhoa] = useState(params.get('tuKhoa') ?? '')
  const [boLoc, setBoLoc] = useState<BoLoc | null>(null)
  const [moLoc, setMoLoc] = useState(Boolean(loc.idChiNhanh || loc.trangThai || loc.idThuNgan || loc.idPhien || loc.tuNgay || loc.denNgay))
  const [duLieu, setDuLieu] = useState<LichSu | null>(null)
  const [loi, setLoi] = useState('')
  const [dangTai, setDangTai] = useState(true)
  const [lanTai, setLanTai] = useState(0)
  const [idMo, setIdMo] = useState<number | null>(() => { const id=Number(params.get('idHoaDon')); return Number.isSafeInteger(id)&&id>0?id:null })
  const [chiTiet, setChiTiet] = useState<ChiTietHoaDon | null>(null)
  const [taiChiTiet, setTaiChiTiet] = useState(false)
  const vungIn = useRef<HTMLDivElement>(null)
  const capNhat = (patch: Partial<LocHoaDon>) => setLoc(old => ({ ...old, trang: 0, ...patch }))
  useEffect(() => {
    const tk=params.get('tuKhoa')??''
    const newLoc={...macDinh,tuKhoa:tk,idChiNhanh:params.get('idChiNhanh')??'',idThuNgan:params.get('idThuNgan')??'',idPhien:params.get('idPhien')??'',tuNgay:params.get('tuNgay')??'',denNgay:params.get('denNgay')??'',trangThai:params.get('trangThai')??''}
    setLoc(newLoc);setTuKhoa(tk)
    setMoLoc(Boolean(newLoc.idChiNhanh||newLoc.idThuNgan||newLoc.idPhien||newLoc.tuNgay||newLoc.denNgay||newLoc.trangThai))
    const id=Number(params.get('idHoaDon'));setIdMo(Number.isSafeInteger(id)&&id>0?id:null)
  }, [params])
  useEffect(() => {
    const c = new AbortController()
    layBoLoc(c.signal).then(d => { if (!c.signal.aborted) setBoLoc(d) }).catch(e => { if (!c.signal.aborted) setLoi(loiTu(e)) })
    return () => c.abort()
  }, [lanTai])
  useEffect(() => {
    const t = window.setTimeout(() => setLoc(old => old.tuKhoa === tuKhoa.trim() ? old : { ...old, tuKhoa: tuKhoa.trim(), trang: 0 }), 350)
    return () => window.clearTimeout(t)
  }, [tuKhoa])
  useEffect(() => {
    const c = new AbortController()
    setDangTai(true)
    setDuLieu(null)
    layHoaDon(loc, c.signal).then(d => {
      if (!c.signal.aborted) {
        if (loc.trang > 0 && d.danhSach.noiDung.length === 0) setLoc(old => ({ ...old, trang: Math.max(0, Math.ceil(d.danhSach.tongSo / old.kichThuoc) - 1) }))
        else setDuLieu(d)
      }
    }).catch(e => { if (!c.signal.aborted) setLoi(loiTu(e)) }).finally(() => { if (!c.signal.aborted) setDangTai(false) })
    return () => c.abort()
  }, [loc, lanTai])
  useEffect(() => {
    if (idMo === null) return
    const c = new AbortController()
    setChiTiet(null); setTaiChiTiet(true)
    layChiTietHoaDon(idMo, c.signal).then(d => { if (!c.signal.aborted) setChiTiet(d) }).catch(e => { if (!c.signal.aborted) { setLoi(loiTu(e)); setIdMo(null) } })
      .finally(() => { if (!c.signal.aborted) setTaiChiTiet(false) })
    return () => c.abort()
  }, [idMo])
  function inHoaDon() {
    if (!vungIn.current || !chiTiet || !daTT(chiTiet.hoaDon)) return
    const win = window.open('', '_blank', 'popup,width=720,height=840')
    if (!win) { setLoi('Trình duyệt đang chặn cửa sổ in. Vui lòng cho phép và thử lại.'); return }
    win.opener = null
    win.document.title = 'Hóa đơn ' + chiTiet.hoaDon.soHoaDon
    const style = win.document.createElement('style')
    style.textContent = 'body{font:14px Arial,sans-serif;padding:24px;color:#111}h2{font-size:20px}table{width:100%;border-collapse:collapse}th,td{padding:8px;border-bottom:1px solid #ddd;text-align:left}.text-end{text-align:right}.fw-bold,.fw-semibold{font-weight:bold}.border-top{border-top:1px solid #ddd}.mb-3{margin-bottom:16px}.py-2{padding-block:8px}.d-flex{display:flex;justify-content:space-between;gap:12px}'
    win.document.head.append(style)
    win.document.body.append(win.document.importNode(vungIn.current, true))
    win.focus()
    win.print()
  }
  const hd = chiTiet?.hoaDon
  const ds = duLieu?.danhSach
  return <div className="container-fluid py-3">
    <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-4">
      <div><h2 className="mb-1">{boLoc?.vaiTro === 'CASHIER' ? 'Hóa đơn của tôi' : 'Lịch sử bán hàng'}</h2><p className="text-secondary mb-0">Tra cứu hóa đơn, giao dịch và sản phẩm đã bán.</p></div>
      <button className="btn btn-outline-secondary" onClick={() => setLanTai(v => v + 1)}><RefreshCw size={16} className="me-2"/>Làm mới</button>
    </div>
    {loi && <CanhBaoLoi noiDung={loi} onDong={() => setLoi('')}/>}
    {duLieu && <TongHopBanHang duLieu={duLieu.tongHop}/>}
    <div className="card border-0 shadow-sm mb-3"><div className="card-body">
      <div className="d-flex flex-wrap gap-2 align-items-center">
        <div className="input-group" style={{ maxWidth: 450 }}><span className="input-group-text bg-white"><Search size={17}/></span>
          <input className="form-control" value={tuKhoa} onChange={e => setTuKhoa(e.target.value)} placeholder="Mã hóa đơn, khách hàng, thu ngân" maxLength={200}/></div>
        <button className={'btn ' + (moLoc ? 'btn-primary' : 'btn-outline-primary')} aria-expanded={moLoc} onClick={() => setMoLoc(v => !v)}><Filter size={16} className="me-1"/>{moLoc ? 'Thu gọn bộ lọc' : 'Bộ lọc'}</button>
        <button className="btn btn-outline-secondary" onClick={() => { setTuKhoa(''); setLoc({ ...macDinh }); }}>Xóa lọc</button>
        <button className="btn btn-outline-secondary" onClick={() => capNhat({ tuNgay: homNay(), denNgay: homNay() })}>Hôm nay</button>
      </div>
      {moLoc && <div className="row g-3 mt-1">
        <div className="col-6 col-lg-3"><label className="form-label">Từ ngày</label><input type="date" className="form-control" value={loc.tuNgay} onChange={e => capNhat({ tuNgay: e.target.value })}/></div>
        <div className="col-6 col-lg-3"><label className="form-label">Đến ngày</label><input type="date" className="form-control" value={loc.denNgay} onChange={e => capNhat({ denNgay: e.target.value })}/></div>
        {boLoc?.vaiTro === 'ADMIN' && <div className="col-md-3"><label className="form-label">Chi nhánh</label><select className="form-select" value={loc.idChiNhanh} onChange={e => capNhat({ idChiNhanh: e.target.value })}><option value="">Tất cả</option>{boLoc.chiNhanh.map(v => <option key={v.id} value={v.id}>{v.ten}</option>)}</select></div>}
        {boLoc && boLoc.vaiTro !== 'CASHIER' && <div className="col-md-3"><label className="form-label">Thu ngân</label><select className="form-select" value={loc.idThuNgan} onChange={e => capNhat({ idThuNgan: e.target.value })}><option value="">Tất cả</option>{loc.idThuNgan && !boLoc.thuNgan.some(t => String(t.id) === loc.idThuNgan) && <option value={loc.idThuNgan}>Nhân viên #{loc.idThuNgan}</option>}{boLoc.thuNgan.map(v => <option key={v.id} value={v.id}>{v.ten}</option>)}</select></div>}
        <div className="col-md-3"><label className="form-label">Phương thức</label><select className="form-select" value={loc.phuongThuc} onChange={e => capNhat({ phuongThuc: e.target.value })}><option value="">Tất cả</option><option value="TIEN_MAT">Tiền mặt</option><option value="QR">QR</option></select></div>
        <div className="col-md-3"><label className="form-label">Trạng thái</label><select className="form-select" value={loc.trangThai} onChange={e => capNhat({ trangThai: e.target.value })}><option value="">Tất cả</option><option value="DA_THANH_TOAN">Đã thanh toán</option><option value="CHUA_HOAN_TAT">Chưa hoàn tất / đã hủy</option></select></div>
        {loc.idPhien && <div className="col-md-3"><label className="form-label">Phiên thu ngân</label><button className="btn btn-outline-secondary d-block" onClick={() => capNhat({ idPhien: '' })}>#{loc.idPhien} <X size={15}/></button></div>}
      </div>}
      <div className="d-flex flex-wrap align-items-center justify-content-between gap-2 mt-3"><span className="text-secondary small">{loc.tuNgay || loc.denNgay ? `Khoảng ngày: ${loc.tuNgay || 'đầu kỳ'} — ${loc.denNgay || 'hiện tại'}` : 'Toàn bộ thời gian'}{loc.idThuNgan ? ' · Đang lọc nhân viên' : ''}{loc.idPhien ? ' · Phiên #' + loc.idPhien : ''}</span>
        <select className="form-select form-select-sm w-auto" aria-label="Sắp xếp hóa đơn" value={loc.sapXep} onChange={e => capNhat({ sapXep: e.target.value })}><option value="MOI_NHAT">Mới nhất</option><option value="CU_NHAT">Cũ nhất</option><option value="TIEN_CAO">Giá trị cao nhất</option><option value="TIEN_THAP">Giá trị thấp nhất</option></select>
      </div>
    </div></div>
    <div className="card border-0 shadow-sm">
      <div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr>
        <th className="ps-3">Hóa đơn</th><th>Chi nhánh / Thu ngân</th><th>Khách hàng</th><th>Thanh toán</th><th className="text-end">Tổng tiền</th><th>Trạng thái</th><th className="text-center">Chi tiết</th>
      </tr></thead><tbody>
        {dangTai ? <tr><td colSpan={7} className="text-center py-5 text-secondary">Đang tải hóa đơn...</td></tr> : (ds?.noiDung ?? []).length === 0 ? <tr><td colSpan={7} className="text-center py-5 text-secondary">{ds ? 'Không có hóa đơn phù hợp.' : 'Chưa tải được dữ liệu.'}</td></tr> :
          ds?.noiDung.map(h => <tr key={h.id}><td className="ps-3"><button className="btn btn-link p-0 text-start fw-semibold" onClick={() => setIdMo(h.id)}>{h.soHoaDon}</button><div className="small text-secondary">{thoiGian(h.thoiGianTao)}</div></td>
            <td>{h.tenChiNhanh}<div className="small text-secondary">{h.tenThuNgan} · Phiên #{h.idPhien}</div></td><td>{h.tenKhachHang}</td><td>{tenPT(h.phuongThuc)}</td><td className="text-end fw-semibold text-nowrap">{tien(h.tienPhaiThanhToan)}<div className="small fw-normal text-secondary">{hienSo(h.soSanPham)} SP</div></td>
            <td><span className={'badge ' + (daTT(h) ? 'text-bg-success' : 'text-bg-secondary')}>{nhanTT(h)}</span></td><td className="text-center"><button className="btn btn-sm btn-outline-primary" title="Xem chi tiết" onClick={() => setIdMo(h.id)}><Eye size={17}/></button></td></tr>)}
      </tbody></table></div>
      <DieuHuongTrang trang={loc.trang} kichThuoc={loc.kichThuoc} tongSo={ds?.tongSo ?? 0} dangTai={dangTai} onTrang={trang => capNhat({ trang })} onKichThuoc={kichThuoc => capNhat({ kichThuoc })}/>
    </div>
    {idMo !== null && <div className="modal d-block" style={{ background: 'rgba(15,23,42,.45)' }} role="dialog" aria-modal="true" aria-label="Chi tiết hóa đơn"><div className="modal-dialog modal-lg modal-dialog-scrollable"><div className="modal-content border-0 shadow">
      <div className="modal-header"><h5 className="modal-title">Chi tiết hóa đơn</h5><button className="btn-close" aria-label="Đóng" onClick={() => setIdMo(null)}/></div>
      <div className="modal-body">{taiChiTiet || !hd ? <div className="text-secondary text-center p-4">Đang tải...</div> : <div ref={vungIn}>
        <h2 className="h4 mb-3">{hd.soHoaDon}</h2><div className="row g-2 mb-3">
          <div className="col-6">Chi nhánh: <b>{hd.tenChiNhanh}</b></div><div className="col-6">Thu ngân: <b>{hd.tenThuNgan}</b></div>
          <div className="col-6">Khách hàng: {hd.tenKhachHang}</div><div className="col-6">Phiên: #{hd.idPhien}</div>
          <div className="col-6">Lập lúc: {thoiGian(hd.thoiGianTao)}</div><div className="col-6">Hoàn tất: {thoiGian(hd.thoiGianHoanTat)}</div>
          <div className="col-6">Phương thức: {tenPT(hd.phuongThuc)}</div><div className="col-6">Trạng thái: {nhanTT(hd)}</div>
        </div>
        <div className="table-responsive mb-3"><table className="table align-middle"><thead><tr><th>Sản phẩm</th><th className="text-end">SL</th><th className="text-end">Đơn giá</th><th className="text-end">Thành tiền</th></tr></thead><tbody>{chiTiet?.sanPham.map((sp, i) => <tr key={i}><td>{sp.tenSanPham}<div className="small text-secondary">{sp.maSanPham}</div></td><td className="text-end">{sp.soLuong}</td><td className="text-end">{tien(sp.donGia)}</td><td className="text-end">{tien(sp.thanhTien)}</td></tr>)}</tbody></table></div>
        <div className="d-flex justify-content-between py-2"><span>Tiền hàng</span><span>{tien(hd.tongTienHang)}</span></div>
        <div className="d-flex justify-content-between py-2"><span>Giảm giá{hd.tenKhuyenMai ? ' · ' + hd.tenKhuyenMai : ''}</span><span>{tien(hd.tongGiamGia)}</span></div>
        {hd.tongTienHang - hd.tongGiamGia - hd.tienPhaiThanhToan > 0.005 && <div className="d-flex justify-content-between py-2"><span>Giảm thêm / điểm thành viên</span><span>{tien(hd.tongTienHang - hd.tongGiamGia - hd.tienPhaiThanhToan)}</span></div>}
        <div className="d-flex justify-content-between border-top fw-bold fs-5 py-2"><span>Phải thanh toán</span><span>{tien(hd.tienPhaiThanhToan)}</span></div>
        <div className="d-flex justify-content-between py-2"><span>Đã xác nhận</span><span>{daTT(hd) ? tien(hd.daThanhToan) : '—'}</span></div>
        {hd.phuongThuc === 'TIEN_MAT' && <><div className="d-flex justify-content-between py-2"><span>Khách đưa</span><span>{tien(hd.tienKhachDua)}</span></div><div className="d-flex justify-content-between py-2"><span>Tiền thừa</span><span>{tien(hd.tienTraLai)}</span></div></>}
      </div>}</div>
      <div className="modal-footer"><button className="btn btn-outline-secondary" onClick={() => setIdMo(null)}>Đóng</button><button className="btn btn-primary" disabled={!hd || !daTT(hd) || taiChiTiet} onClick={inHoaDon}><Printer size={17} className="me-2"/>In lại hóa đơn</button></div>
    </div></div></div>}
  </div>
}
