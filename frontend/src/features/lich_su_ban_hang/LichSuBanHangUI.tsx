import { ChevronLeft, ChevronRight } from 'lucide-react'
import type { TongHop } from './lichSuBanHangApi'

const vnd = new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND', maximumFractionDigits: 2 })
const so = new Intl.NumberFormat('vi-VN')
export const tien = (value: number | null) => value === null ? '—' : vnd.format(value)
export const hienSo = (value: number) => so.format(value)
export const loiTu = (e: unknown) => e instanceof Error ? e.message : 'Có lỗi xảy ra.'
export const thoiGian = (value: string | null) => value ? new Date(value).toLocaleString('vi-VN') : '—'
export const ngay = (value: string) => value.split('-').reverse().join('/')
export function homNay() {
  const p = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Ho_Chi_Minh', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date())
  const v = (key: string) => p.find(x => x.type === key)?.value ?? ''
  return v('year') + '-' + v('month') + '-' + v('day')
}
export function thongKe(t: TongHop) {
  return [{ label: 'Doanh thu đã xác nhận', value: tien(t.doanhThu) }, { label: 'Hóa đơn đã thanh toán', value: hienSo(t.soDon) }, { label: 'Sản phẩm bán ra', value: hienSo(t.soSanPham) }]
}
export function TongHopBanHang({ duLieu }: { duLieu: TongHop }) {
  return <div className="row g-3 mb-3">{thongKe(duLieu).map(card =>
    <div className="col-md-4" key={card.label}><div className="card border-0 shadow-sm h-100"><div className="card-body">
      <div className="text-secondary small">{card.label}</div><div className="fs-3 fw-bold mt-2">{card.value}</div>
    </div></div></div>)}</div>
}
export function DieuHuongTrang({ trang, kichThuoc, tongSo, onTrang, onKichThuoc, dangTai = false }: {
  trang: number; kichThuoc: number; tongSo: number; onTrang: (n: number) => void
  onKichThuoc: (n: number) => void; dangTai?: boolean
}) {
  const tongTrang = Math.max(1, Math.ceil(tongSo / kichThuoc))
  return <div className="d-flex flex-wrap align-items-center justify-content-between gap-3 p-3 border-top">
    <div className="d-flex align-items-center gap-2"><label className="text-secondary small">Hiển thị</label>
      <select aria-label="Số dòng mỗi trang" value={kichThuoc} className="form-select form-select-sm w-auto" onChange={e => onKichThuoc(Number(e.target.value))}>
        {[10, 20, 50, 100].map(n => <option key={n}>{n}</option>)}
      </select><span className="text-secondary small">/ trang · Tổng {hienSo(tongSo)}</span>
    </div>
    <div className="d-flex align-items-center gap-2">
      <button type="button" className="btn btn-sm btn-outline-secondary" disabled={dangTai || trang <= 0} onClick={() => onTrang(trang - 1)} aria-label="Trang trước"><ChevronLeft size={17}/></button>
      <span className="small">Trang {Math.min(trang + 1, tongTrang)} / {tongTrang}</span>
      <button type="button" className="btn btn-sm btn-outline-secondary" disabled={dangTai || trang + 1 >= tongTrang} onClick={() => onTrang(trang + 1)} aria-label="Trang sau"><ChevronRight size={17}/></button>
    </div>
  </div>
}
