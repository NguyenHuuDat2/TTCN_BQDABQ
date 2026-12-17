import { guiYeuCauGhi } from '../dang_nhap/xacThucApi'

export type NhanVienCa = { id: number; hoTen: string; tenDangNhap: string; maQr: string | null }
export type PhanCongNhanVien = {
  idPhanCongCa: number
  idTaiKhoanThuNgan: number
  tenThuNgan: string
  tenDangNhapThuNgan: string
  coPhien: boolean
  dangMo: boolean
  laThuNganChinh: boolean
  trangThaiChamCong: string
  thoiGianVao: string | null
  thoiGianRa: string | null
  maQr: string | null
}
export type CaLamViec = {
  idCaLamViec: number
  ngayLamViec: string
  loaiCa: string
  tenCa: string
  gioBatDau: string
  gioKetThuc: string
  quaDem: boolean
  trangThai: string
  coTheSuaLich: boolean
  coThePhanCong: boolean
  trangThaiPhien: string
  nhanVien: PhanCongNhanVien[]
}
export type LuuCa = {
  idCaLamViec?: number
  ngayLamViec: string
  tenCa: string
  gioBatDau: string
  gioKetThuc: string
  idTaiKhoanThuNgans: number[]
  idThuNganChinh: number | null
  moNgay?: boolean
  thoiLuongPhut?: number
}
const url = '/api/quan-ly-ca'
async function doc<T>(r: Response): Promise<T> {
  if (!r.ok) {
    const b = await r.json().catch(() => null)
    throw new Error(b?.detail ?? b?.thongBao ?? b?.message ?? `Yêu cầu thất bại (HTTP ${r.status}).`)
  }
  if (r.status === 204 || r.headers.get('content-length') === '0') return undefined as T
  return r.json() as Promise<T>
}
export async function layDanhSachCa(ngay: string, signal?: AbortSignal): Promise<CaLamViec[]> {
  return doc(await fetch(`${url}?${new URLSearchParams({ ngay })}`, { credentials: 'same-origin', cache: 'no-store', signal }))
}
export async function layDanhSachNhanVien(signal?: AbortSignal): Promise<NhanVienCa[]> {
  return doc(await fetch(`${url}/nhan-vien`, { credentials: 'same-origin', cache: 'no-store', signal }))
}
export async function luuCa(data: LuuCa): Promise<CaLamViec> {
  return doc(await guiYeuCauGhi(`${url}/phan-cong`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }))
}
