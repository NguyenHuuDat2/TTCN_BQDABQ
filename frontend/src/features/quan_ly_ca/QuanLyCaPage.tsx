import { QRCodeSVG } from 'qrcode.react'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { useCallback, useEffect, useState, type FormEvent } from 'react'
import { CalendarDays, Clock3, Plus, RefreshCw, Save, Users, X, QrCode } from 'lucide-react'
import { layDanhSachCa, layDanhSachNhanVien, luuCa, type CaLamViec, type LuuCa, type NhanVienCa } from './quanLyCaApi'

const mauCa = [
  { tenCa: 'Ca sáng', gioBatDau: '06:00', gioKetThuc: '14:00' },
  { tenCa: 'Ca chiều', gioBatDau: '14:00', gioKetThuc: '22:00' },
  { tenCa: 'Ca tối', gioBatDau: '18:00', gioKetThuc: '22:00' },
  { tenCa: 'Ca hành chính', gioBatDau: '08:00', gioKetThuc: '17:00' },
  { tenCa: 'Ca tăng cường', gioBatDau: '17:00', gioKetThuc: '21:00' },
  { tenCa: 'Ca đêm', gioBatDau: '22:00', gioKetThuc: '06:00' },
]
const homNay = () => new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Ho_Chi_Minh', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date())
const loiTu = (e: unknown) => e instanceof Error ? e.message : 'Có lỗi xảy ra.'
function nhan(trangThai: string) {
  switch (trangThai) {
    case 'DANG_DIEN_RA': return ['Đang trong ca', 'success']
    case 'KET_THUC': return ['Đã hết giờ', 'secondary']
    default: return ['Dự kiến', 'primary']
  }
}
type Phieu = LuuCa & { khoaGio: boolean; khoaNhanVien: number[]; khoaChinh: boolean }
export default function QuanLyCaPage() {
  const [ngay, setNgay] = useState(homNay)
  const [ca, setCa] = useState<CaLamViec[]>([])
  const [nv, setNv] = useState<NhanVienCa[]>([])
  const [phieu, setPhieu] = useState<Phieu | null>(null)
  const [tuKhoa, setTuKhoa] = useState('')
  const [loi, setLoi] = useState('')
  const [thongBao, setThongBao] = useState('')
  const [dangTai, setDangTai] = useState(true)
  const [dangLuu, setDangLuu] = useState(false)
  const [theQr, setTheQr] = useState<{ ten: string; taiKhoan: string; ma: string } | null>(null)
  const tai = useCallback(async (signal?: AbortSignal) => {
    setDangTai(true)
    try {
      const [ds, nhanVien] = await Promise.all([layDanhSachCa(ngay, signal), layDanhSachNhanVien(signal)])
      if (!signal?.aborted) { setCa(ds); setNv(nhanVien) }
    } catch (e) { if (!signal?.aborted) setLoi(loiTu(e)) }
    finally { if (!signal?.aborted) setDangTai(false) }
  }, [ngay])
  useEffect(() => {
    const ac = new AbortController()
    void tai(ac.signal)
    return () => ac.abort()
  }, [tai])
  useEffect(() => {
    if (!thongBao) return
    const timer = window.setTimeout(() => setThongBao(''), 3500)
    return () => window.clearTimeout(timer)
  }, [thongBao])

  function them(moNgay = false) {
    setTuKhoa('')
    setPhieu({ ngayLamViec: moNgay ? homNay() : ngay, ...mauCa[0], ...(moNgay ? { tenCa: 'Ca tự do', moNgay: true, thoiLuongPhut: 120 } : {}), idTaiKhoanThuNgans: [], idThuNganChinh: null, khoaGio: false, khoaNhanVien: [], khoaChinh: false })
    setLoi('')
  }
  function sua(c: CaLamViec) {
    setTuKhoa('')
    setPhieu({ idCaLamViec: c.idCaLamViec, ngayLamViec: c.ngayLamViec, tenCa: c.tenCa,
      gioBatDau: c.gioBatDau.slice(0, 5), gioKetThuc: c.gioKetThuc.slice(0, 5),
      idTaiKhoanThuNgans: c.nhanVien.map(n => n.idTaiKhoanThuNgan),
      idThuNganChinh: c.nhanVien.find(n => n.laThuNganChinh)?.idTaiKhoanThuNgan ?? null,
      khoaNhanVien: c.nhanVien.filter(n => n.coPhien).map(n => n.idTaiKhoanThuNgan), khoaGio: !c.coTheSuaLich, khoaChinh: c.trangThaiPhien !== "CHUA_MO" })
    setLoi('')
  }
  async function luu(event: FormEvent) {
    event.preventDefault()
    if (!phieu || dangLuu) return
    if (!phieu.idThuNganChinh || !phieu.idTaiKhoanThuNgans.includes(phieu.idThuNganChinh)) { setLoi("Vui lòng chọn một thu ngân chính."); return }
    setDangLuu(true); setLoi('')
    try {
      const { idCaLamViec, ngayLamViec, tenCa, gioBatDau, gioKetThuc, idTaiKhoanThuNgans, idThuNganChinh, moNgay, thoiLuongPhut } = phieu
      const ketQua = await luuCa({ idCaLamViec, ngayLamViec, tenCa, gioBatDau, gioKetThuc, idTaiKhoanThuNgans, idThuNganChinh, moNgay, thoiLuongPhut })
      setPhieu(null)
      setThongBao(moNgay ? 'Đã tạo ca tự do. Thu ngân chính có thể quét QR mở phiên ngay.' : 'Đã lưu lịch phân công.')
      if (ketQua.ngayLamViec !== ngay) { setCa([]); setNgay(ketQua.ngayLamViec) }
      else await tai()
    } catch (e) { setLoi(loiTu(e)) } finally { setDangLuu(false) }
  }
  function inThe() {
    const card = document.getElementById('the-qr-in')
    const win = window.open('', '_blank', 'width=420,height=560')
    if (!win || !card) { setLoi('Không mở được cửa sổ in. Vui lòng cho phép pop-up.'); return }
    win.document.title = 'Thẻ QR nhân viên POS_D'
    const style = win.document.createElement('style')
    style.textContent = 'body{font:16px Arial;text-align:center;margin:24px} #the-qr-in{border:1px solid #aaa;border-radius:12px;padding:20px;width:260px;margin:auto} svg{display:block;margin:12px auto} @media print{body{margin:0}}'
    win.document.head.appendChild(style)
    win.document.body.appendChild(win.document.importNode(card,true))
    win.focus(); win.print()
  }
  const soDangBan = ca.reduce((sum, c) => sum + c.nhanVien.filter(n => n.dangMo).length, 0)
  const dsChon = [...nv]
  const caSua = ca.find(c => c.idCaLamViec === phieu?.idCaLamViec)
  for (const n of caSua?.nhanVien ?? []) {
    if (!dsChon.some(x => x.id === n.idTaiKhoanThuNgan)) dsChon.push({ id: n.idTaiKhoanThuNgan, hoTen: n.tenThuNgan, tenDangNhap: n.tenDangNhapThuNgan, maQr: n.maQr })
  }

  return <section className="p-3 p-md-4 w-100 text-start">
    <div className="d-flex justify-content-between align-items-start gap-3 flex-wrap mb-4">
      <div><h1 className="h3 fw-bold mb-1">Quản lý ca làm việc</h1><p className="text-secondary mb-0">Mỗi ca một phiên chung, một thu ngân chính và nhiều nhân viên hỗ trợ.</p></div>
      <div className="d-flex gap-2 flex-wrap"><button className="btn btn-outline-secondary" disabled={dangLuu || dangTai} onClick={() => void tai()}><RefreshCw size={16} className="me-1"/> Làm mới</button><button className="btn btn-primary" disabled={dangLuu || dangTai || ngay < homNay()} onClick={()=>them()}><Plus size={17} className="me-1"/> Tạo ca</button><button className="btn btn-success" disabled={dangLuu || dangTai || !!phieu} onClick={()=>them(true)}><Clock3 size={17} className="me-1"/> Ca tự do · mở ngay</button></div>
    </div>
    {loi && !phieu && <CanhBaoLoi noiDung={loi} onDong={() => setLoi('')} />}
    {!loi && thongBao && <CanhBaoLoi loai="thanh-cong" noiDung={thongBao} onDong={() => setThongBao('')} />}
    <div className="card border-0 shadow-sm mb-3"><div className="card-body d-flex align-items-end flex-wrap gap-3">
      <div><label className="form-label fw-semibold"><CalendarDays size={16} className="me-1"/> Ngày làm việc</label><input aria-label="Ngày làm việc" type="date" className="form-control" value={ngay} disabled={!!phieu || dangLuu} onChange={e => { if (e.target.value) { setNgay(e.target.value); setCa([]); setLoi('') } }}/></div>
      <button className="btn btn-outline-primary" disabled={!!phieu || dangLuu} onClick={() => { setNgay(homNay()); setLoi('') }}>Hôm nay</button>
      <div className="ms-md-auto d-flex gap-2 flex-wrap"><span className="badge text-bg-light border p-2">{ca.length} ca</span><span className="badge text-bg-success p-2">{soDangBan} đang bán hàng</span><span className="badge text-bg-primary p-2">{ca.filter(c => c.trangThaiPhien === "DANG_MO").length} phiên đang mở</span></div>
    </div></div>
    {dangTai ? <div className="p-4 text-secondary">Đang tải lịch...</div> : ca.length === 0 ? <div className="card border-0 shadow-sm text-center p-5"><Clock3 className="mx-auto text-secondary mb-3" size={34}/><h2 className="h5">Chưa có ca trong ngày</h2><p className="text-secondary mb-3">Tạo ca theo mẫu hoặc đặt khung giờ tùy chỉnh.</p><div><button className="btn btn-primary" disabled={ngay < homNay()} onClick={()=>them()}><Plus size={16} className="me-1"/> Tạo ca làm việc</button></div></div> : <div className="row g-3">
      {ca.map(c => {
        const [label, color] = nhan(c.trangThai)
        return <div className="col-12 col-xl-6" key={c.idCaLamViec}><div className="card border-0 shadow-sm h-100"><div className="card-body p-3 p-md-4">
          <div className="d-flex justify-content-between align-items-start gap-2">
            <div><h2 className="h5 fw-bold mb-1">{c.tenCa} {c.loaiCa === "TU_DO" && <span className="badge text-bg-info ms-1">Tự do</span>}</h2><div className="text-secondary"><Clock3 size={15} className="me-1"/>{c.gioBatDau.slice(0, 5)} – {c.gioKetThuc.slice(0, 5)} {c.quaDem && <span>(hôm sau)</span>}</div></div>
            <span className={`badge text-bg-${color}`}>{label}</span>
          </div>
          <div className="d-flex align-items-center gap-2 flex-wrap mt-3 small">
            <span className={'badge text-bg-'+(c.trangThaiPhien==='CHUA_MO'?'primary':'success')}>Phân công</span><span>→</span>
            <span className={'badge text-bg-'+(c.trangThaiPhien==='DANG_MO'?'primary':c.trangThaiPhien==='CHUA_MO'?'light':'success')}>Phiên chung</span><span>→</span>
            <span className={'badge text-bg-'+(c.trangThaiPhien==='CHO_DOI_SOAT'?'primary':c.trangThaiPhien==='DA_DOI_SOAT'?'success':'light')}>Đóng / đối soát</span>
          </div><hr/><div className="d-flex justify-content-between align-items-center mb-2"><span className="fw-semibold"><Users size={16} className="me-1"/> Nhân viên ({c.nhanVien.length})</span><button className="btn btn-sm btn-outline-primary" disabled={!c.coThePhanCong || dangLuu} onClick={() => sua(c)}>Chỉnh sửa</button></div>
          {c.nhanVien.length === 0 && <div className="text-secondary small p-2">Chưa phân công.</div>}
          {c.nhanVien.map(n => <div className="border rounded-3 p-3 mb-2" key={n.idPhanCongCa}>
            <div className="d-flex justify-content-between gap-2 align-items-start flex-wrap"><div><div className="fw-semibold">{n.tenThuNgan}</div><div className="text-secondary small">{n.tenDangNhapThuNgan} · {n.laThuNganChinh ? 'Thu ngân chính' : 'Hỗ trợ'}</div></div><span className={`badge text-bg-${n.dangMo ? 'success' : n.coPhien ? 'secondary' : 'light'}`}>{n.dangMo ? 'Đang trong ca' : n.coPhien ? 'Đã ra ca' : 'Chưa vào ca'}</span></div>
            <div className="small text-secondary mt-2">Vào: {n.thoiGianVao ?? '—'} · Ra: {n.thoiGianRa ?? '—'}</div>
            {n.maQr && <button className="btn btn-sm btn-outline-primary mt-2" onClick={() => setTheQr({ten: n.tenThuNgan, taiKhoan: n.tenDangNhapThuNgan, ma: n.maQr!})}><QrCode size={15} className="me-1"/> Thẻ QR / In</button>}
          </div>)}
        </div></div></div>
      })}
    </div>}
    {phieu && <div className="position-fixed top-0 start-0 w-100 h-100 d-flex align-items-center justify-content-center p-3" style={{ background: '#11182777', zIndex: 1055 }} role="dialog" aria-modal="true" aria-label="Cấu hình ca"><form onSubmit={e => void luu(e)} className="card shadow border-0 w-100" style={{ maxWidth: 660, maxHeight: '92vh' }}><div className="card-header bg-white d-flex justify-content-between align-items-center py-3"><h2 className="h5 mb-0">{phieu.idCaLamViec ? 'Chỉnh sửa ca' : phieu.moNgay ? 'Tạo ca tự do' : 'Tạo ca làm việc'}</h2><button type="button" className="btn btn-sm btn-light" disabled={dangLuu} onClick={() => setPhieu(null)} aria-label="Đóng"><X size={18}/></button></div><div className="card-body overflow-auto">
      {loi && <div className="alert alert-danger py-2" role="alert">{loi}</div>}
      {phieu.moNgay ? <div className="mb-3">
        <div className="alert alert-info small">Ca bắt đầu ngay khi lưu, theo giờ máy chủ. Thu ngân chính vẫn phải quét QR và kiểm đếm tiền đầu ca. Không mở lại phiên đã đóng.</div>
        <label className="form-label" htmlFor="ten-ca-tu-do">Tên ca</label><input id="ten-ca-tu-do" className="form-control mb-3" value={phieu.tenCa} maxLength={100} required disabled={dangLuu} onChange={e=>setPhieu(old=>old&&({...old,tenCa:e.target.value}))}/>
        <label className="form-label" htmlFor="thoi-luong">Thời lượng ca</label><select id="thoi-luong" className="form-select" disabled={dangLuu} value={phieu.thoiLuongPhut ?? 120} onChange={e=>setPhieu(old=>old&&({...old,thoiLuongPhut:Number(e.target.value)}))}>
            <option value={15}>15 phút (kiểm thử nhanh)</option><option value={30}>30 phút</option><option value={60}>1 giờ</option><option value={120}>2 giờ</option><option value={240}>4 giờ</option><option value={480}>8 giờ</option><option value={720}>12 giờ</option>
        </select>
      </div> : <fieldset disabled={dangLuu || phieu.khoaGio}><label className="form-label fw-semibold">Chọn mẫu ca</label><div className="d-flex flex-wrap gap-2 mb-3">{mauCa.map(m => <button type="button" className={`btn btn-sm btn-outline-${phieu.tenCa === m.tenCa ? 'primary' : 'secondary'}`} key={m.tenCa} onClick={() => setPhieu(old => old && ({ ...old, ...m }))}>{m.tenCa}</button>)}</div>
        <label className="form-label" htmlFor="ten-ca">Tên ca</label><input id="ten-ca" className="form-control mb-3" maxLength={100} required value={phieu.tenCa} onChange={e => setPhieu(old => old && ({ ...old, tenCa: e.target.value }))}/>
        <div className="row g-2 mb-3"><div className="col"><label htmlFor="bat-dau" className="form-label">Bắt đầu</label><input className="form-control" id="bat-dau" type="time" required value={phieu.gioBatDau} onChange={e => setPhieu(old => old && ({ ...old, gioBatDau: e.target.value }))}/></div><div className="col"><label htmlFor="ket-thuc" className="form-label">Kết thúc</label><input className="form-control" id="ket-thuc" type="time" required value={phieu.gioKetThuc} onChange={e => setPhieu(old => old && ({ ...old, gioKetThuc: e.target.value }))}/></div></div></fieldset>}
      {!phieu.moNgay && phieu.gioKetThuc < phieu.gioBatDau && <p className="small text-primary">Ca kết thúc vào ngày hôm sau.</p>}
      {phieu.khoaGio && <p className="small text-secondary">Đã khóa khung giờ vì ca bắt đầu hoặc phát sinh phiên.</p>}
      <div className="d-flex justify-content-between"><label htmlFor="tim-nv" className="fw-semibold mb-2">Chọn nhân viên</label><span className="text-secondary small">Đã chọn {phieu.idTaiKhoanThuNgans.length}</span></div>
      <input id="tim-nv" className="form-control mb-2" placeholder="Tìm tên hoặc tài khoản" value={tuKhoa} onChange={e => setTuKhoa(e.target.value)}/>
      <div className="border rounded p-2" style={{ maxHeight: 220, overflowY: 'auto' }}>
        {dsChon.filter(n => (n.hoTen + ' ' + n.tenDangNhap).toLocaleLowerCase('vi').includes(tuKhoa.trim().toLocaleLowerCase('vi'))).map(n => <label key={n.id} className="d-flex gap-2 align-items-center p-2 border-bottom"><input type="checkbox" className="form-check-input m-0" checked={phieu.idTaiKhoanThuNgans.includes(n.id)} disabled={dangLuu || phieu.khoaNhanVien.includes(n.id) || (phieu.khoaChinh && phieu.idThuNganChinh === n.id)} onChange={e => setPhieu(old => old && ({ ...old, idTaiKhoanThuNgans: e.target.checked ? [...old.idTaiKhoanThuNgans, n.id] : old.idTaiKhoanThuNgans.filter(x => x !== n.id), idThuNganChinh: !e.target.checked && old.idThuNganChinh === n.id ? null : old.idThuNganChinh }))}/><span>{n.hoTen} <span className="text-secondary small">({n.tenDangNhap}) {phieu.khoaNhanVien.includes(n.id) && ' · Đã chấm công'}</span></span></label>)}
      </div>
      <label className="form-label fw-semibold mt-3" htmlFor="chinh">Thu ngân chính (bắt buộc)</label>
      <select id="chinh" className="form-select" required disabled={dangLuu || phieu.khoaChinh} value={phieu.idThuNganChinh ?? ''} onChange={e => setPhieu(old => old && ({ ...old, idThuNganChinh: Number(e.target.value) || null }))}>
        <option value="">Chọn thu ngân chính</option>{dsChon.filter(n => phieu.idTaiKhoanThuNgans.includes(n.id)).map(n => <option key={n.id} value={n.id}>{n.hoTen} ({n.tenDangNhap})</option>)}
      </select><p className="text-secondary small mt-2">Chỉ người này được kiểm đếm và mở/đóng phiên. {phieu.khoaChinh && 'Đã khóa người chịu trách nhiệm.'}</p>
    </div><div className="card-footer bg-white d-flex justify-content-end gap-2 py-3"><button type="button" className="btn btn-outline-secondary" disabled={dangLuu} onClick={() => setPhieu(null)}>Hủy</button><button className="btn btn-primary" disabled={dangLuu}><Save size={16} className="me-1"/>{dangLuu ? 'Đang lưu...' : phieu.moNgay ? 'Tạo ca tự do' : 'Lưu phân công'}</button></div></form></div>}
    {theQr && <div role="dialog" aria-modal="true" aria-label="Thẻ QR nhân viên" className="position-fixed top-0 start-0 w-100 h-100 d-flex align-items-center justify-content-center p-3" style={{background:'#11182777',zIndex:1056}}>
      <div className="card shadow p-3" style={{width:340}}>
        <div id="the-qr-in" className="text-center border rounded p-3">
          <h2 className="h5">POS_D · Thẻ nhân viên</h2><p className="fw-bold mb-1">{theQr.ten}</p><p className="small text-secondary">{theQr.taiKhoan}</p>
          <QRCodeSVG value={theQr.ma} size={200} level="M" marginSize={4}/><p className="small mb-0">Quét mã để xác nhận vào/ra ca</p>
        </div>
        <div className="d-flex gap-2 mt-3 justify-content-end"><button className="btn btn-outline-secondary" onClick={()=>setTheQr(null)}>Đóng</button><button className="btn btn-primary" onClick={inThe}>In thẻ QR</button></div>
      </div>
    </div>}
  </section>
}
