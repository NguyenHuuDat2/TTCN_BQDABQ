import { useCallback, useEffect, useRef, useState, type FormEvent } from 'react'
import { Camera, CheckCircle2, Clock3, Lock, LockOpen, RefreshCw, ScanLine, Wallet } from 'lucide-react'
import { Html5Qrcode, Html5QrcodeSupportedFormats } from 'html5-qrcode'
import CanhBaoLoi from '../../components/CanhBaoLoi'
import { dongPhien, layPhanCongCuaToi, layPhienHienTai, moPhien, raCa, vaoCa, type PhanCongCa, type PhienThuNgan } from './caThuNganApi'

const tienViet = new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND', maximumFractionDigits: 0 })
const loiTu = (e: unknown) => e instanceof Error ? e.message : 'Có lỗi xảy ra.'
const tenCa = (s: string) => (({ SANG: 'Ca sáng', CHIEU: 'Ca chiều', TOI: 'Ca tối' } as Record<string,string>)[s] ?? s)
const nhan: Record<string, string> = {
  CO_THE_MO: 'Có thể mở phiên', CHUA_DEN_GIO: 'Chưa đến giờ', HET_GIO: 'Đã hết giờ',
  DANG_LAM: 'Đang trong ca', CHO_THU_NGAN_CHINH: 'Chờ thu ngân chính mở phiên',
  CO_THE_VAO: 'Có thể vào ca', DA_RA: 'Đã ra ca', DA_DONG: 'Phiên đã đóng',
}

// Tuần tự hóa việc giải phóng camera khi đổi ca, rời trang hoặc React StrictMode remount.
let hangDoiCamera: Promise<void> = Promise.resolve()
let soMayQuet = 0

function MayQuetQr({ onQuet }: { onQuet: (ma: string) => void }) {
  const onQuetRef = useRef(onQuet)
  const vungQuet = useRef<HTMLDivElement>(null)
  const [lanThu, setLanThu] = useState(0)
  const [trangThai, setTrangThai] = useState<'KHOI_DONG' | 'DANG_QUET' | 'LOI'>('KHOI_DONG')
  const [loiCamera, setLoiCamera] = useState('')
  useEffect(() => { onQuetRef.current = onQuet }, [onQuet])

  useEffect(() => {
    const div = vungQuet.current
    if (!div) return
    const reader = document.createElement('div')
    // ID riêng cho mỗi lần start, tránh cleanup cũ làm ảnh hưởng lần quét mới.
    reader.id = 'quet-qr-nhan-vien-' + (++soMayQuet)
    div.appendChild(reader)
    let huy = false
    let daQuet = false
    let scanner: Html5Qrcode | null = null
    const dungStream = () => {
      reader.querySelectorAll('video').forEach(video => {
        const stream = video.srcObject
        if (typeof MediaStream !== 'undefined' && stream instanceof MediaStream)
          stream.getTracks().forEach(track => track.stop())
        video.srcObject = null
      })
    }
    const khoiDong = hangDoiCamera.catch(() => {}).then(async () => {
      if (huy) return
      try {
        if (!window.isSecureContext || !navigator.mediaDevices?.getUserMedia)
          throw new Error('Camera chỉ hoạt động trên localhost hoặc HTTPS.')
        scanner = new Html5Qrcode(reader.id, { formatsToSupport: [Html5QrcodeSupportedFormats.QR_CODE], verbose: false })
        await scanner.start(
          { facingMode: 'environment' },
          { fps: 10, qrbox: (w, h) => {
            const canh = Math.floor(Math.min(w, h) * 0.72)
            return { width: canh, height: canh }
          } },
          ma => {
            const maDoc = ma.trim()
            if (huy || daQuet || !maDoc) return
            daQuet = true
            onQuetRef.current(maDoc)
          },
          () => { /* Khung hình chưa đọc được QR: tiếp tục quét. */ },
        )
        if (!huy && !daQuet) setTrangThai('DANG_QUET')
      } catch (e) {
        if (huy) return
        const msg = String(e)
        const camQuyen = /NotAllowedError|PermissionDenied|permission denied|permission dismissed/i.test(msg)
        const khongCo = /NotFoundError|DevicesNotFound/i.test(msg)
        const dangBan = /NotReadableError|TrackStartError|Could not start video source/i.test(msg)
        setLoiCamera(camQuyen ? 'Camera chưa được cấp quyền. Bấm biểu tượng camera trên thanh địa chỉ, cho phép rồi thử lại trên trang này.'
          : khongCo ? 'Không tìm thấy camera. Kiểm tra camera hoặc dùng máy quét QR.'
          : dangBan ? 'Camera đang bận hoặc không truy cập được. Đóng ứng dụng khác đang dùng camera rồi thử lại.'
          : 'Không thể mở camera. ' + msg)
        setTrangThai('LOI')
        // Một lần khởi động lỗi vẫn cần thu hồi stream nếu thư viện đã lấy được.
        try { if (scanner?.isScanning) await scanner.stop() } catch { /* đã dừng */ }
        dungStream()
        try { scanner?.clear() } catch { /* vùng quét đã mất */ }
      }
    })
    return () => {
      huy = true
      // Chờ start hoàn thành trước stop; đồng thời ngăn callback cũ gửi mã sau khi rời trang.
      hangDoiCamera = khoiDong.catch(() => {}).then(async () => {
        try { if (scanner?.isScanning) await scanner.stop() } catch { /* đã dừng */ }
        // Dự phòng giải phóng MediaStream nếu phần tử video vẫn còn sau lỗi của thư viện.
        dungStream()
        try { scanner?.clear() } catch { /* vùng quét đã mất */ }
        reader.remove()
      })
    }
  }, [lanThu])

  return <div className="mt-3 rounded-3 border bg-light p-3" style={{ maxWidth: 440 }}>
    <div className="d-flex align-items-center gap-2 mb-2">
      <Camera size={18} className="text-primary flex-shrink-0"/>
      <span className="fw-semibold">{trangThai === 'DANG_QUET' ? 'Camera đang quét QR' : trangThai === 'LOI' ? 'Không thể truy cập camera' : 'Đang mở camera…'}</span>
      {trangThai === 'KHOI_DONG' && <span className="spinner-border spinner-border-sm text-primary ms-auto" role="status" aria-label="Đang mở camera"/>}
      {trangThai === 'DANG_QUET' && <span className="badge text-bg-success ms-auto">Sẵn sàng</span>}
    </div>
    <div ref={vungQuet} className="overflow-hidden rounded-2" />
    {trangThai === 'DANG_QUET' && <p className="small text-secondary mt-2 mb-0 text-center">Đưa mã QR nhân viên vào vùng quét.</p>}
    {trangThai === 'KHOI_DONG' && <p className="small text-secondary mb-0">Nếu trình duyệt hỏi, hãy cho phép sử dụng camera.</p>}
    {trangThai === 'LOI' && <div>
      <p className="small text-danger mb-2" role="alert">{loiCamera}</p>
      <button type="button" className="btn btn-sm btn-outline-primary" onClick={()=>{setTrangThai('KHOI_DONG');setLoiCamera('');setLanThu(n=>n+1)}}><RefreshCw size={15} className="me-1"/> Thử lại camera</button>
    </div>}
  </div>
}

export default function CaThuNganPage() {
  const [phanCong, setPhanCong] = useState<PhanCongCa[]>([])
  const [phien, setPhien] = useState<PhienThuNgan | null>(null)
  const [id, setId] = useState<number | null>(null)
  const [qr, setQr] = useState('')
  const [camera, setCamera] = useState(true)
  const [tien, setTien] = useState('')
  const [xacNhan, setXacNhan] = useState(false)
  const [loi, setLoi] = useState('')
  const [thongBao, setThongBao] = useState('')
  const [dangTai, setDangTai] = useState(true)
  const [dangLuu, setDangLuu] = useState(false)
  const lanTai = useRef(0)
  const dangGhi = useRef(false)

  const tai = useCallback(async (signal?: AbortSignal, nen = false) => {
    if (nen && dangGhi.current) return
    const lan = ++lanTai.current
    if (!nen) setDangTai(true)
    try {
      const [ds, p] = await Promise.all([layPhanCongCuaToi(signal), layPhienHienTai(signal)])
      if (signal?.aborted || lan !== lanTai.current) return
      setPhanCong(ds); setPhien(p)
      setId(cu => p ? ds.find(c => c.idPhien === p.id && c.trangThaiMo === 'DANG_LAM')?.idPhanCongCa ?? null
        : ds.some(c => c.idPhanCongCa === cu) ? cu : ds.find(c => ['CO_THE_MO','CO_THE_VAO'].includes(c.trangThaiMo))?.idPhanCongCa ?? ds[0]?.idPhanCongCa ?? null)
    } catch (e) { if (!signal?.aborted && !nen && lan === lanTai.current) setLoi(loiTu(e)) }
    finally { if (!signal?.aborted && !nen) setDangTai(false) }
  }, [])
  useEffect(() => {
    const ac = new AbortController()
    void tai(ac.signal)
    const timer = window.setInterval(() => { void tai(ac.signal, true) }, 15000)
    return () => { ac.abort(); window.clearInterval(timer) }
  }, [tai])
  useEffect(() => {
    if (!thongBao) return
    const timer = window.setTimeout(() => setThongBao(''), 3500)
    return () => window.clearTimeout(timer)
  }, [thongBao])
  const ca = phanCong.find(c => c.idPhanCongCa === id)
  const dangLam = !!phien && ca?.trangThaiMo === 'DANG_LAM' && ca.idPhien === phien.id
  const chinh = ca?.laThuNganChinh ?? false
  const coTheMo = !phien && ca?.trangThaiMo === 'CO_THE_MO' && chinh
  const coTheVao = !phien && ca?.trangThaiMo === 'CO_THE_VAO' && !chinh
  const coTheThaoTac = coTheMo || coTheVao || dangLam
  const canTien = coTheMo || (dangLam && chinh)
  const daDong = ca?.trangThaiMo === 'DA_DONG'
  const daRa = ca?.trangThaiMo === 'DA_RA'
  const buoc = daDong || daRa ? 3 : dangLam ? 2 : 1
  const hienCamera = camera && coTheThaoTac && !dangTai && !dangLuu && !qr.trim()
  const tienHopLe = tien.trim() !== '' && Number.isFinite(Number(tien)) && Number(tien) >= 0

  async function xuLy(e: FormEvent) {
    e.preventDefault()
    if (!ca || dangLuu || !coTheThaoTac || !qr.trim()) return
    if (canTien && !tienHopLe) { setLoi('Nhập số tiền kiểm đếm hợp lệ.'); return }
    if (dangLam && chinh && !xacNhan) { setLoi('Vui lòng xác nhận đóng phiên vĩnh viễn.'); return }
    dangGhi.current = true; ++lanTai.current
    setDangLuu(true); setLoi(''); setCamera(false)
    try {
      if (coTheMo) { await moPhien(ca.idPhanCongCa, Number(tien), qr.trim()); setThongBao('Đã mở phiên chung.') }
      else if (coTheVao) { await vaoCa(ca.idPhanCongCa, qr.trim()); setThongBao('Đã vào ca. Bạn có thể bán hàng.') }
      else if (dangLam && phien) {
        if (chinh) { await dongPhien(phien.id, Number(tien), qr.trim()); setThongBao('Đã đóng phiên và chuyển sang đối soát.') }
        else { await raCa(phien.id, qr.trim()); setThongBao('Đã ra ca. Phiên chung vẫn hoạt động.') }
      }
      setQr(''); setTien(''); setXacNhan(false)
      await tai()
    } catch (e) { setLoi(loiTu(e)) }
    finally { dangGhi.current = false; setDangLuu(false) }
  }

  return <section className="p-3 p-md-4 w-100 text-start">
    <div className="d-flex justify-content-between align-items-start flex-wrap gap-3 mb-4">
      <div><h1 className="h3 fw-bold mb-1">Ca thu ngân</h1><p className="text-secondary mb-0">Chấm công QR và quản lý phiên bán hàng chung của ca.</p></div>
      <button className="btn btn-outline-secondary" disabled={dangLuu || dangTai} onClick={()=>void tai()}><RefreshCw size={16} className="me-1"/> Làm mới</button>
    </div>
    {loi && <CanhBaoLoi noiDung={loi} onDong={()=>setLoi('')}/>}
    {!loi && thongBao && <CanhBaoLoi loai="thanh-cong" noiDung={thongBao} onDong={()=>setThongBao('')}/>}
    <div className="card shadow-sm border-0 mb-3"><div className="card-body p-4">
      <label htmlFor="ca" className="form-label fw-semibold">Ca được phân công</label>
      {dangTai ? <p className="text-secondary">Đang tải...</p> : <select id="ca" className="form-select" value={id ?? ''} disabled={!!phien || dangLuu} onChange={e=>{setId(Number(e.target.value)||null);setQr('');setTien('');setCamera(true);setXacNhan(false)}}>
        {!phanCong.length && <option value="">Chưa có phân công</option>}
        {phanCong.map(c=><option key={c.idPhanCongCa} value={c.idPhanCongCa}>{tenCa(c.loaiCa)} · {c.ngayLamViec} · {c.gioBatDau} – {c.gioKetThuc} · {nhan[c.trangThaiMo]}</option>)}
      </select>}
      {ca && <div className="mt-3 d-flex flex-wrap gap-2 align-items-center">
        <span className={'badge text-bg-'+(chinh?'primary':'secondary')}>{chinh?'Thu ngân chính':'Nhân viên hỗ trợ'}</span>
        <span className="badge text-bg-light border">{nhan[ca.trangThaiMo]}</span>
        <span className="small text-secondary">Chịu trách nhiệm phiên: {ca.tenThuNganChinh ?? 'Chưa phân công'}</span>
      </div>}
      {ca && <div className="d-flex align-items-center mt-4 mb-2">
        {['Phân công','Vào ca / bán hàng','Kết thúc'].map((label,i)=><div key={label} className="d-flex align-items-center flex-fill">
          <div className="text-center flex-fill"><div className={'rounded-circle mx-auto d-flex align-items-center justify-content-center text-white '+(i+1<buoc?'bg-success':i+1===buoc?'bg-primary':'bg-secondary')} style={{width:30,height:30}}>{i+1<buoc?<CheckCircle2 size={18}/>:i+1}</div><div className="small fw-semibold mt-2">{label}</div></div>
          {i<2 && <div className={'flex-fill border-top border-2 '+(i+1<buoc?'border-success':'border-secondary-subtle')}/>}
        </div>)}
      </div>}
    </div></div>
    {dangLam && phien && chinh && <div className="row g-3 mb-3">
      {[
        ['Tiền đầu ca', tienViet.format(phien.tienDauCa)],
        ['Doanh thu tiền mặt',tienViet.format(phien.doanhThuTienMat)],
        ['Doanh thu QR',tienViet.format(phien.doanhThuQr)],
        ['Tiền dự kiến trong két',tienViet.format(phien.tienDuKienCuoiCa)],
        ['Hóa đơn toàn ca',String(phien.soHoaDon)],
      ].map(([label,value])=><div key={label} className="col-6 col-lg"><div className="card border-0 shadow-sm h-100"><div className="card-body"><div className="small text-secondary mb-2">{label}</div><div className="h5 fw-bold mb-0">{value}</div></div></div></div>)}
    </div>}
    {ca && <div className="card border-0 shadow-sm"><div className="card-body p-4">
      <h2 className="h5 fw-bold mb-3">{daDong?'Phiên đã đóng':daRa?'Đã hoàn tất ca':dangLam?(chinh?'Đóng phiên chung':'Ra ca'):coTheMo?'Kiểm đếm và mở phiên':coTheVao?'Quét QR vào ca':'Trạng thái ca'}</h2>
      {daDong ? <div className="alert alert-secondary mb-0"><Lock size={18} className="me-2"/>Phiên đã kết thúc và không thể mở lại. Hãy chờ ca tiếp theo.</div>
        : daRa ? <div className="alert alert-success mb-0">Bạn đã ra ca lúc {ca.thoiGianRa ?? '—'}. Không thể bán hàng tiếp trong ca này.</div>
        : !coTheThaoTac ? <div className="alert alert-light border mb-0"><Clock3 size={18} className="me-2"/>{nhan[ca.trangThaiMo]}. {ca.trangThaiMo==='CHO_THU_NGAN_CHINH'?'Không cần mở phiên riêng.':''}</div>
        : <form onSubmit={e=>void xuLy(e)}>
          {dangLam && <p className="small text-secondary">Phiên #{phien?.id} · Vào ca: {ca.thoiGianVao ?? '—'}</p>}
          {dangLam && !chinh && <div className="alert alert-info">Bạn có thể bán hàng chung phiên. Quét QR ra ca chỉ kết thúc công việc của bạn, không đóng phiên của người khác.</div>}
          {dangLam && chinh && <div className="alert alert-warning">Đóng phiên sẽ kết thúc ca vĩnh viễn. Nhân viên hỗ trợ phải ra ca trước; không thể yêu cầu mở lại.</div>}
          {canTien && <div className="mb-3"><label htmlFor="tien" className="form-label fw-semibold"><Wallet size={16} className="me-1"/>{coTheMo?'Tiền mặt đầu ca':'Tiền mặt thực tế cuối ca'}</label><input id="tien" type="number" min="0" step="1" required className="form-control" value={tien} disabled={dangLuu} onChange={e=>setTien(e.target.value)}/>{dangLam && phien && tienHopLe && <p className="small mt-1 text-secondary">Chênh lệch dự kiến: {tienViet.format(Number(tien)-phien.tienDuKienCuoiCa)}</p>}</div>}
          <label htmlFor="ma-qr" className="form-label fw-semibold"><ScanLine size={17} className="me-1"/>Mã QR nhân viên của bạn</label>
          <div className="input-group mb-2"><input id="ma-qr" className="form-control" type="password" autoComplete="off" placeholder="Quét bằng máy quét QR hoặc camera" value={qr} required disabled={dangLuu} onChange={e=>{setQr(e.target.value);if(e.target.value.trim())setCamera(false)}} onKeyDown={e=>{if(e.key==='Enter')e.preventDefault()}}/><button type="button" className="btn btn-outline-primary" disabled={dangLuu} onClick={()=>{if(hienCamera)setCamera(false);else{setQr('');setCamera(true)}}}><Camera size={17} className="me-1"/>{hienCamera?'Tắt camera':qr?'Quét lại':'Mở camera'}</button></div>
          {qr && <p className="small text-success">Đã nhận mã QR. Máy chủ sẽ kiểm tra khi xác nhận.</p>}
          {hienCamera && <MayQuetQr onQuet={ma=>{setQr(ma);setCamera(false)}}/>}
          {dangLam && chinh && <label className="form-check my-3"><input type="checkbox" className="form-check-input" checked={xacNhan} onChange={e=>setXacNhan(e.target.checked)}/><span className="form-check-label">Tôi xác nhận đóng phiên và không thể mở lại.</span></label>}
          <button className={'btn mt-3 '+(dangLam&&chinh?'btn-danger':'btn-primary')} disabled={dangLuu || !qr.trim() || (canTien&&!tienHopLe) || (dangLam&&chinh&&!xacNhan)}>
            {dangLam?<Lock size={17} className="me-1"/>:<LockOpen size={17} className="me-1"/>}{dangLuu?'Đang xử lý...':coTheMo?'Mở phiên':coTheVao?'Vào ca':chinh?'Đóng phiên vĩnh viễn':'Ra ca'}
          </button>
        </form>}
    </div></div>}
  </section>
}
