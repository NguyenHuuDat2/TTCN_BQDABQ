import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { CalendarDays, Eye, RefreshCw, Search, Filter, ReceiptText } from 'lucide-react'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { layNhanVien, layChiTietNhanVien, type NhanVien, type Trang, type LocNhanVien, type ChiTietNhanVien } from './lichSuBanHangApi'
import { DieuHuongTrang, TongHopBanHang, hienSo, homNay, loiTu, ngay, thoiGian, tien } from './LichSuBanHangUI'

const macDinh: LocNhanVien = { tuNgay: '', denNgay: '', tuKhoa: '', trang: 0, kichThuoc: 10, sapXep: 'TEN' }
function tenTrangThai(t: string | null) {
  switch (t) {
    case 'DANG_MO': return 'Đang mở'
    case 'CHO_DOI_SOAT': return 'Chờ đối soát'
    case 'DA_DOI_SOAT': return 'Đã đối soát'
    case 'DA_DONG': return 'Đã đóng'
    default: return t ?? 'Chưa mở'
  }
}
export default function NhanVienChiNhanhPage() {
  const [loc, setLoc] = useState<LocNhanVien>(macDinh)
  const [tuKhoa, setTuKhoa] = useState('')
  const [ds, setDs] = useState<Trang<NhanVien> | null>(null)
  const [loi, setLoi] = useState('')
  const [dangTai, setDangTai] = useState(true)
  const [moLoc, setMoLoc] = useState(false)
  const [lanTai, setLanTai] = useState(0)
  const [idMo, setIdMo] = useState<number | null>(null)
  const [lich, setLich] = useState<ChiTietNhanVien | null>(null)
  const [taiLich, setTaiLich] = useState(false)
  const [trangLich, setTrangLich] = useState(0)
  const [sizeLich, setSizeLich] = useState(10)
  const capNhat = (p: Partial<LocNhanVien>) => setLoc(old => ({ ...old, trang: 0, ...p }))
  const hrefHoaDon = (id: number) => {
    const q = new URLSearchParams({ idThuNgan: String(id) })
    if (loc.tuNgay) q.set('tuNgay', loc.tuNgay)
    if (loc.denNgay) q.set('denNgay', loc.denNgay)
    return '/lich-su-ban-hang?' + q.toString()
  }
  useEffect(() => {
    const t = window.setTimeout(() => setLoc(old => old.tuKhoa === tuKhoa.trim() ? old : { ...old, tuKhoa: tuKhoa.trim(), trang: 0 }), 350)
    return () => window.clearTimeout(t)
  }, [tuKhoa])
  useEffect(() => {
    const c = new AbortController()
    setDangTai(true); setDs(null)
    layNhanVien(loc, c.signal).then(d => {
      if (!c.signal.aborted) {
        if (loc.trang > 0 && d.noiDung.length === 0) setLoc(old => ({ ...old, trang: Math.max(0, Math.ceil(d.tongSo / old.kichThuoc) - 1) }))
        else setDs(d)
      }
    }).catch(e => { if (!c.signal.aborted) setLoi(loiTu(e)) }).finally(() => { if (!c.signal.aborted) setDangTai(false) })
    return () => c.abort()
  }, [loc, lanTai])
  useEffect(() => {
    if (idMo === null) return
    const c = new AbortController()
    setLich(null); setTaiLich(true)
    layChiTietNhanVien(idMo, { tuNgay: loc.tuNgay, denNgay: loc.denNgay, trang: trangLich, kichThuoc: sizeLich }, c.signal)
      .then(d => { if (!c.signal.aborted) setLich(d) }).catch(e => { if (!c.signal.aborted) { setLoi(loiTu(e)); setIdMo(null) } })
      .finally(() => { if (!c.signal.aborted) setTaiLich(false) })
    return () => c.abort()
  }, [idMo, loc.tuNgay, loc.denNgay, trangLich, sizeLich, lanTai])
  function moChiTiet(id: number) { setTrangLich(0); setIdMo(id) }
  return <div className="container-fluid py-3">
    <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-4">
      <div><h2 className="mb-1">Nhân viên chi nhánh</h2><p className="text-secondary mb-0">Thông tin, lịch làm việc và doanh số của từng thu ngân.</p></div>
      <button className="btn btn-outline-secondary" onClick={() => setLanTai(n => n+1)}><RefreshCw size={16} className="me-2"/>Làm mới</button>
    </div>
    {loi && <CanhBaoLoi noiDung={loi} onDong={() => setLoi('')}/>}
    <div className="card border-0 shadow-sm mb-3"><div className="card-body">
      <div className="d-flex flex-wrap align-items-center gap-2"><div className="input-group" style={{ maxWidth: 450 }}>
        <span className="input-group-text bg-white"><Search size={17}/></span><input className="form-control" placeholder="Họ tên, tài khoản, số điện thoại" maxLength={200} value={tuKhoa} onChange={e => setTuKhoa(e.target.value)}/>
      </div><button className={'btn ' + (moLoc ? 'btn-primary' : 'btn-outline-primary')} aria-expanded={moLoc} onClick={() => setMoLoc(v => !v)}><Filter size={16} className="me-1"/>{moLoc ? 'Thu gọn bộ lọc' : 'Bộ lọc'}</button>
        <button className="btn btn-outline-secondary" onClick={() => { setTuKhoa(''); setLoc({ ...macDinh }); }}>Xóa lọc</button><button className="btn btn-outline-secondary" onClick={() => capNhat({ tuNgay: homNay(), denNgay: homNay() })}>Hôm nay</button></div>
      {moLoc && <div className="row g-3 mt-1"><div className="col-md-4"><label className="form-label">Từ ngày</label><input className="form-control" type="date" value={loc.tuNgay} onChange={e => capNhat({ tuNgay: e.target.value })}/></div><div className="col-md-4"><label className="form-label">Đến ngày</label><input className="form-control" type="date" value={loc.denNgay} onChange={e => capNhat({ denNgay: e.target.value })}/></div></div>}
      <div className="d-flex flex-wrap align-items-center justify-content-between gap-2 mt-3"><span className="small text-secondary">{loc.tuNgay || loc.denNgay ? `Kỳ thống kê: ${loc.tuNgay || 'đầu kỳ'} — ${loc.denNgay || 'hiện tại'}` : 'Toàn bộ thời gian'} · Chỉ tính doanh thu đã xác nhận</span>
        <select className="form-select form-select-sm w-auto" aria-label="Sắp xếp nhân viên" value={loc.sapXep} onChange={e => capNhat({ sapXep: e.target.value })}><option value="TEN">Tên nhân viên</option><option value="DOANH_THU">Doanh thu cao nhất</option><option value="SO_DON">Số đơn nhiều nhất</option></select>
      </div></div></div>
    <div className="card border-0 shadow-sm"><div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr><th className="ps-3">Nhân viên</th><th>Điện thoại</th><th>Trạng thái</th><th className="text-end">Số đơn</th><th className="text-end">Sản phẩm</th><th className="text-end">Doanh thu</th><th className="text-center">Thao tác</th></tr></thead><tbody>
      {dangTai ? <tr><td colSpan={7} className="text-center text-secondary py-5">Đang tải nhân viên...</td></tr> : !ds?.noiDung.length ? <tr><td colSpan={7} className="text-center text-secondary py-5">{ds ? 'Không có nhân viên phù hợp.' : 'Chưa tải được dữ liệu.'}</td></tr> :
        ds.noiDung.map(n => <tr key={n.id}><td className="ps-3"><span className="fw-semibold">{n.hoTen}</span><div className="small text-secondary">{n.tenDangNhap}</div></td><td>{n.soDienThoai || '—'}</td><td><span className={'badge ' + (n.trangThai === 'HOAT_DONG' ? 'text-bg-success' : 'text-bg-secondary')}>{n.trangThai === 'HOAT_DONG' ? 'Hoạt động' : n.trangThai === 'BI_KHOA' ? 'Bị khóa' : n.trangThai}</span></td><td className="text-end">{hienSo(n.soDon)}</td><td className="text-end">{hienSo(n.soSanPham)}</td><td className="text-end text-nowrap fw-semibold">{tien(n.doanhThu)}</td>
          <td><div className="d-flex flex-wrap justify-content-center gap-2"><button className="btn btn-sm btn-outline-primary" title="Xem thông tin và lịch làm việc" onClick={() => moChiTiet(n.id)}><Eye size={16}/> Chi tiết</button><Link className="btn btn-sm btn-outline-secondary" to={hrefHoaDon(n.id)}><ReceiptText size={16}/> Hóa đơn</Link></div></td></tr>)}
    </tbody></table></div><DieuHuongTrang trang={loc.trang} kichThuoc={loc.kichThuoc} tongSo={ds?.tongSo ?? 0} onTrang={trang => capNhat({ trang })} onKichThuoc={kichThuoc => capNhat({ kichThuoc })} dangTai={dangTai}/></div>
    {idMo !== null && <div className="modal d-block" style={{ background: 'rgba(15,23,42,.45)' }} role="dialog" aria-modal="true" aria-label="Nhân viên và lịch làm việc"><div className="modal-dialog modal-xl modal-dialog-scrollable"><div className="modal-content border-0 shadow">
      <div className="modal-header"><h5 className="modal-title">Thông tin nhân viên</h5><button className="btn-close" aria-label="Đóng" onClick={() => setIdMo(null)}/></div>
      <div className="modal-body">{taiLich || !lich ? <div className="text-secondary text-center py-5">Đang tải lịch làm việc...</div> : <>
        <div className="d-flex flex-wrap justify-content-between align-items-center mb-3"><div><h4 className="mb-1">{lich.nhanVien.hoTen}</h4><div className="text-secondary">{lich.nhanVien.tenDangNhap} · {lich.nhanVien.soDienThoai || 'Chưa có điện thoại'} · {lich.nhanVien.trangThai === 'HOAT_DONG' ? 'Hoạt động' : lich.nhanVien.trangThai}</div></div><Link className="btn btn-outline-primary" to={hrefHoaDon(lich.nhanVien.id)}><ReceiptText size={17} className="me-2"/>Lịch sử hóa đơn</Link></div>
        <TongHopBanHang duLieu={lich.nhanVien}/>
        <h5 className="mt-4 mb-3"><CalendarDays size={20} className="me-2"/>Lịch làm việc và chấm công</h5>
        <div className="table-responsive"><table className="table table-hover align-middle"><thead className="table-light"><tr><th>Ngày / Ca</th><th>Giờ dự kiến</th><th>Nhiệm vụ</th><th>Vào ca</th><th>Ra ca</th><th>Phiên chung</th></tr></thead><tbody>
          {lich.lichLamViec.noiDung.length === 0 ? <tr><td colSpan={6} className="text-center text-secondary py-4">Chưa có lịch làm việc trong kỳ.</td></tr> : lich.lichLamViec.noiDung.map(c => <tr key={c.idCa}><td>{ngay(c.ngayLamViec)}<div className="small text-secondary">{c.tenCa}</div></td>
            <td>{thoiGian(c.gioBatDau)}<div className="small text-secondary">đến {thoiGian(c.gioKetThuc)}</div></td><td><span className={'badge ' + (c.thuNganChinh ? 'text-bg-primary' : 'text-bg-secondary')}>{c.thuNganChinh ? 'Thu ngân chính' : 'Hỗ trợ'}</span></td><td>{thoiGian(c.vaoCa)}</td><td>{thoiGian(c.raCa)}</td><td>{tenTrangThai(c.trangThaiPhien)}</td></tr>)}
        </tbody></table></div>
        <DieuHuongTrang trang={trangLich} kichThuoc={sizeLich} tongSo={lich.lichLamViec.tongSo} onTrang={setTrangLich} onKichThuoc={n => { setSizeLich(n); setTrangLich(0) }}/>
      </>}</div><div className="modal-footer"><button className="btn btn-secondary" onClick={() => setIdMo(null)}>Đóng</button></div>
    </div></div></div>}
  </div>
}
