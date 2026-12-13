import { useEffect, useState, type FormEvent } from 'react'
import {
  layDanhSachSanPham,
  type SanPham,
} from '../san_pham/sanPhamApi'
import { nhapKho } from './tonKhoApi'

type Props = {
  tenChiNhanh: string
  onDaNhap: () => void
  onDangLuuChange?: (dangLuu: boolean) => void
}

export default function NhapKhoForm({
  tenChiNhanh,
  onDaNhap,
  onDangLuuChange,
}: Props) {
  const [sanPham, setSanPham] = useState<SanPham[]>([])
  const [idSanPham, setIdSanPham] = useState('')
  const [soLuong, setSoLuong] = useState('')
  const [lyDo, setLyDo] = useState('')
  const [dangTai, setDangTai] = useState(true)
  const [dangLuu, setDangLuu] = useState(false)
  const [loi, setLoi] = useState('')
  const [thongBao, setThongBao] = useState('')

  useEffect(() => {
    const controller = new AbortController()

    async function taiSanPham() {
      try {
        const ds = await layDanhSachSanPham(controller.signal)
        if (!controller.signal.aborted) {
          setSanPham(ds.filter(sp => sp.trangThai === 'DANG_DUNG'))
        }
      } catch (error) {
        if (!controller.signal.aborted) {
          setLoi(error instanceof Error ? error.message : 'Không tải được sản phẩm.')
        }
      } finally {
        if (!controller.signal.aborted) setDangTai(false)
      }
    }

    void taiSanPham()
    return () => controller.abort()
  }, [])

  async function luu(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (dangLuu || dangTai) return

    const sl = Number(soLuong)
    if (!sanPham.some(sp => String(sp.id) === idSanPham)
        || !Number.isInteger(sl) || sl <= 0 || sl > 2147483647
        || !lyDo.trim() || lyDo.trim().length > 255) {
      setLoi('Vui lòng kiểm tra sản phẩm, số lượng và lý do nhập kho.')
      setThongBao('')
      return
    }

    setDangLuu(true)
    onDangLuuChange?.(true)
    setLoi('')
    setThongBao('')

    try {
      const ketQua = await nhapKho({
        idSanPham: Number(idSanPham),
        soLuong: sl,
        lyDo: lyDo.trim(),
      })

      setThongBao(`Nhập kho thành công. Tồn mới: ${ketQua.soLuongHienCo}.`)
      setSoLuong('')
      setLyDo('')
      onDaNhap()
    } catch (error) {
      setLoi(error instanceof Error ? error.message : 'Không thể nhập kho.')
    } finally {
      setDangLuu(false)
      onDangLuuChange?.(false)
    }
  }

  return (
    <form onSubmit={luu}>
      <p className="small text-secondary mb-3">Chi nhánh: <strong>{tenChiNhanh}</strong></p>

      {loi && <div className="alert alert-danger py-2" role="alert">{loi}</div>}
      {thongBao && <div className="alert alert-success py-2" role="status">{thongBao}</div>}

      <fieldset disabled={dangLuu || dangTai}>
        <label htmlFor="nhap-kho-san-pham" className="form-label">Sản phẩm</label>
        <select
          id="nhap-kho-san-pham"
          className="form-select mb-3"
          value={idSanPham}
          onChange={e => setIdSanPham(e.target.value)}
          required
        >
          <option value="">{dangTai ? 'Đang tải sản phẩm...' : 'Chọn sản phẩm'}</option>
          {sanPham.map(sp => (
            <option key={sp.id} value={sp.id}>
              {sp.maSanPham} - {sp.tenSanPham}
            </option>
          ))}
        </select>

        <label htmlFor="nhap-kho-so-luong" className="form-label">Số lượng nhập</label>
        <input
          id="nhap-kho-so-luong"
          type="number"
          className="form-control mb-3"
          min={1}
          max={2147483647}
          step={1}
          value={soLuong}
          onChange={e => setSoLuong(e.target.value)}
          required
        />

        <label htmlFor="nhap-kho-ly-do" className="form-label">Lý do nhập kho</label>
        <textarea
          id="nhap-kho-ly-do"
          className="form-control mb-3"
          rows={3}
          maxLength={255}
          value={lyDo}
          onChange={e => setLyDo(e.target.value)}
          required
        />

        <button type="submit" className="btn btn-primary w-100"
          disabled={dangLuu || dangTai || sanPham.length === 0}>
          {dangLuu ? 'Đang lưu...' : 'Xác nhận nhập kho'}
        </button>
      </fieldset>
    </form>
  )
}
