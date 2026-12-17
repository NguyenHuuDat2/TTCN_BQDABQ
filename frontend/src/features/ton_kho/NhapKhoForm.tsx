import { useEffect, useRef, useState, type FormEvent } from 'react'
import { Search, Trash2 } from 'lucide-react'
import { layDanhSachSanPham, type SanPham } from '../san_pham/sanPhamApi'
import { nhapKhoNhieu, LoiTonKho, type NhapKhoNhieuRequest, type TonKho } from './tonKhoApi'

type Props = {
  tenChiNhanh: string
  danhSachTonKho: TonKho[]
  onDaNhap: () => void
  onDangLuuChange?: (dangLuu: boolean) => void
}
const MAX = 2147483647
function chuanHoa(v: string) {
  return v.normalize('NFD').replace(/\p{M}/gu, '').replace(/đ/gi, 'd').toLowerCase().trim()
}

export default function NhapKhoForm({ tenChiNhanh, danhSachTonKho, onDaNhap, onDangLuuChange }: Props) {
  const [sanPham, setSanPham] = useState<SanPham[]>([])
  const [tuKhoa, setTuKhoa] = useState('')
  const [soLuong, setSoLuong] = useState<Record<number, string>>({})
  const [lyDo, setLyDo] = useState('')
  const [chiXemDaChon, setChiXemDaChon] = useState(false)
  const [dangTai, setDangTai] = useState(true)
  const [dangLuu, setDangLuu] = useState(false)
  const [choKiemTra, setChoKiemTra] = useState(false)
  const [loi, setLoi] = useState('')
  const [thongBao, setThongBao] = useState('')
  const yeuCau = useRef<NhapKhoNhieuRequest | null>(null)
  const dangGui = useRef(false)
  const khoa = dangLuu || choKiemTra

  useEffect(() => {
    const controller = new AbortController()
    layDanhSachSanPham(controller.signal)
      .then(ds => {
        if (!controller.signal.aborted) setSanPham(ds.filter(sp => sp.trangThai === 'DANG_DUNG'))
      })
      .catch(e => {
        if (!controller.signal.aborted) setLoi(e instanceof Error ? e.message : 'Không tải được sản phẩm.')
      })
      .finally(() => { if (!controller.signal.aborted) setDangTai(false) })
    return () => controller.abort()
  }, [])

  const tonKho = new Map(danhSachTonKho.map(x => [x.idSanPham, x.soLuongHienCo]))
  const daChon = sanPham.filter(sp => (soLuong[sp.id] ?? '').trim() !== '')
  const hopLe = daChon.length > 0 && daChon.length <= 200 && daChon.every(sp => {
    const sl = Number(soLuong[sp.id])
    return Number.isInteger(sl) && sl > 0 && sl <= MAX && sl + (tonKho.get(sp.id) ?? 0) <= MAX
  })
  const tong = daChon.reduce((n, sp) => {
    const sl = Number(soLuong[sp.id])
    return n + (Number.isInteger(sl) && sl > 0 && sl <= MAX ? sl : 0)
  }, 0)
  const tim = chuanHoa(tuKhoa)
  const ketQua = sanPham.filter(sp => (!chiXemDaChon || (soLuong[sp.id] ?? '') !== '') &&
    chuanHoa(`${sp.tenSanPham} ${sp.maSanPham} ${sp.maVach ?? ''}`).includes(tim))

  function doiSoLuong(id: number, sl: string) {
    setSoLuong(cu => ({ ...cu, [id]: sl }))
    setLoi('')
    setThongBao('')
  }

  async function luu(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (dangGui.current || dangTai) return
    if (!yeuCau.current) {
      if (!hopLe || !lyDo.trim() || lyDo.trim().length > 255) {
        setLoi('Chọn 1–200 mặt hàng, nhập số lượng nguyên dương hợp lệ và lý do nhập kho.')
        return
      }
      yeuCau.current = {
        maYeuCau: crypto.randomUUID(),
        lyDo: lyDo.trim(),
        sanPham: daChon.map(sp => ({ idSanPham: sp.id, soLuong: Number(soLuong[sp.id]) })),
      }
    }
    dangGui.current = true
    setDangLuu(true)
    onDangLuuChange?.(true)
    setLoi('')
    setThongBao('')
    let chuaRoKetQua = choKiemTra
    try {
      const kq = await nhapKhoNhieu(yeuCau.current)
      if (!kq || typeof kq.maChungTu !== 'string' || typeof kq.soMatHang !== 'number' || typeof kq.tongSoLuong !== 'number') {
        throw new Error('Kết quả nhập kho chưa hợp lệ.')
      }
      setThongBao(`Nhập thành công ${kq.soMatHang} mặt hàng, ${kq.tongSoLuong.toLocaleString('vi-VN')} đơn vị. Chứng từ: ${kq.maChungTu}`)
      yeuCau.current = null
      chuaRoKetQua = false
      setChoKiemTra(false)
      setSoLuong({})
      setTuKhoa('')
      setChiXemDaChon(false)
      setLyDo('')
      onDaNhap()
    } catch (e) {
      // Neu da mat ket noi mot lan, khong tu y tao ma yeu cau moi.
      if (!choKiemTra && e instanceof LoiTonKho && [400, 401, 403, 404, 409, 422].includes(e.status)) {
        yeuCau.current = null
        chuaRoKetQua = false
        setLoi(e.message)
      } else {
        chuaRoKetQua = true
        setLoi(`Chưa xác định kết quả. Giữ cửa sổ mở và bấm Kiểm tra lại (không nhập trùng). ${e instanceof Error ? e.message : ''}`)
      }
      setChoKiemTra(chuaRoKetQua)
    } finally {
      dangGui.current = false
      setDangLuu(false)
      onDangLuuChange?.(chuaRoKetQua)
    }
  }

  return (
    <form onSubmit={luu} noValidate>
      <p className="small text-secondary mb-2">Chi nhánh: <strong>{tenChiNhanh}</strong></p>
      <p className="small text-secondary">Nhập số lượng trực tiếp vào các dòng cần nhập. Bỏ trống các mặt hàng khác. Tồn mới là dự kiến.</p>
      {loi && <div className="alert alert-danger py-2" role="alert">{loi}</div>}
      {thongBao && <div className="alert alert-success py-2 text-break" role="status">{thongBao}</div>}
      <fieldset disabled={khoa || dangTai} className="border-0 p-0 m-0" style={{ minWidth: 0 }}>
        <div className="input-group mb-2">
          <span className="input-group-text bg-white"><Search size={16} /></span>
          <input className="form-control" type="search" aria-label="Tìm sản phẩm nhập kho" placeholder="Tìm tên, mã hoặc mã vạch..." value={tuKhoa} onChange={e => setTuKhoa(e.target.value)} onKeyDown={e => { if (e.key === 'Enter') e.preventDefault() }} />
        </div>
        <div className="d-flex justify-content-between align-items-center gap-2 mb-2 flex-wrap">
          <label className="form-check small mb-0">
            <input className="form-check-input" type="checkbox" checked={chiXemDaChon} onChange={e => { setChiXemDaChon(e.target.checked); setTuKhoa('') }} />
            Chỉ xem hàng đã chọn ({daChon.length})
          </label>
          <button className="btn btn-sm btn-outline-secondary" type="button" disabled={!daChon.length} onClick={() => { setSoLuong({}); setLoi(''); setThongBao('') }}>Xóa danh sách</button>
        </div>
        <div className="table-responsive border rounded mb-3" style={{ maxHeight: 'min(42dvh, 380px)', overflowY: 'auto' }}>
          <table className="table table-sm align-middle mb-0">
            <thead className="table-light sticky-top"><tr><th>Sản phẩm</th><th className="text-end text-nowrap">Tồn cũ</th><th style={{ minWidth: 100 }}>SL nhập</th><th className="text-end text-nowrap">Tồn mới</th><th></th></tr></thead>
            <tbody>
              {ketQua.map(sp => {
                const cu = tonKho.get(sp.id) ?? 0
                const sl = Number(soLuong[sp.id] ?? '')
                const coNhap = (soLuong[sp.id] ?? '') !== ''
                const dung = Number.isInteger(sl) && sl > 0 && sl <= MAX && cu + sl <= MAX
                return <tr key={sp.id} className={coNhap && dung ? 'table-success' : ''}>
                  <td><div className="fw-semibold small">{sp.tenSanPham}</div><div className="text-secondary small">{sp.maSanPham} · {sp.donViTinh}</div></td>
                  <td className="text-end">{cu}</td>
                  <td><input aria-label={`Số lượng nhập ${sp.tenSanPham}`} className={`form-control form-control-sm ${coNhap && !dung ? 'is-invalid' : ''}`} type="number" min={1} max={MAX} step={1} value={soLuong[sp.id] ?? ''} placeholder="—" onChange={e => doiSoLuong(sp.id, e.target.value)} onKeyDown={e => { if (e.key === 'Enter') e.preventDefault() }} /></td>
                  <td className="text-end fw-semibold">{coNhap && !dung ? '—' : cu + (dung ? sl : 0)}</td>
                  <td><button className="btn btn-sm btn-outline-danger" type="button" aria-label={`Bỏ ${sp.tenSanPham} khỏi danh sách nhập`} disabled={!coNhap} onClick={() => doiSoLuong(sp.id, '')}><Trash2 size={14}/></button></td>
                </tr>
              })}
              {ketQua.length === 0 && <tr><td colSpan={5} className="text-center text-secondary py-3">{dangTai ? 'Đang tải sản phẩm…' : 'Không có sản phẩm phù hợp.'}</td></tr>}
            </tbody>
          </table>
        </div>
        <label className="form-label" htmlFor="nhap-kho-ly-do">Lý do nhập kho (chung cho đợt nhập)</label>
        <textarea id="nhap-kho-ly-do" className="form-control mb-3" rows={2} maxLength={255} value={lyDo} onChange={e => setLyDo(e.target.value)} required />
      </fieldset>
      <div className="border-top pt-2 d-flex flex-wrap align-items-center justify-content-between gap-2">
        <div><strong>{daChon.length} mặt hàng</strong><div className="small text-secondary">Tổng SL nhập: {tong.toLocaleString('vi-VN')}</div></div>
        <button type="submit" className="btn btn-primary" disabled={dangLuu || dangTai || (!choKiemTra && (!hopLe || !lyDo.trim()))}>
          {dangLuu ? 'Đang xử lý…' : choKiemTra ? 'Kiểm tra lại đợt nhập' : 'Xác nhận nhập kho'}
        </button>
      </div>
    </form>
  )
}
