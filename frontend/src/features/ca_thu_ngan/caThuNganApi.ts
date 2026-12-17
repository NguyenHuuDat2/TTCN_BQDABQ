import { guiYeuCauGhi } from '../dang_nhap/xacThucApi'

export type TrangThaiMo = 'CO_THE_MO' | 'CHUA_DEN_GIO' | 'HET_GIO' | 'DANG_LAM' | 'CHO_THU_NGAN_CHINH' | 'CO_THE_VAO' | 'DA_RA' | 'DA_DONG'
export type PhanCongCa = {
  idPhanCongCa: number
  idCaLamViec: number
  ngayLamViec: string
  loaiCa: string
  gioBatDau: string
  gioKetThuc: string
  tenChiNhanh: string
  trangThaiMo: TrangThaiMo
  laThuNganChinh: boolean
  tenThuNganChinh: string | null
  idPhien: number | null
  thoiGianVao: string | null
  thoiGianRa: string | null
}
export type PhienThuNgan = {
  id: number
  ngayLamViec: string
  loaiCa: string
  tenChiNhanh: string
  tenThuNgan: string
  thoiGianMo: string
  thoiGianDong: string | null
  tienDauCa: number
  doanhThuTienMat: number
  doanhThuQr: number
  tienDuKienCuoiCa: number
  tienThucTe: number | null
  tienChenhLech: number | null
  soHoaDon: number
  trangThai: string
}
export type GiaoDichDoiSoat = { soHoaDon: string; idNguoiBan: number; tenNguoiBan: string; thoiGian: string | null; phuongThuc: string | null; soTien: number | null; trangThai: string | null }
export type DoanhSoNhanVien = { idNhanVien: number; tenNhanVien: string; laThuNganChinh: boolean; soHoaDon: number; doanhThuTienMat: number; doanhThuQr: number; doanhThu: number }
export type DoiSoatChiTiet = { phien: PhienThuNgan; giaoDich: GiaoDichDoiSoat[]; doanhSoNhanVien: DoanhSoNhanVien[] }
const url = '/api/thu-ngan'
async function docJson<T>(response: Response): Promise<T> {
  if (!response.ok) {
    let thongBao = `Yêu cầu thất bại (HTTP ${response.status}).`
    if (response.status === 401) thongBao = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
    else {
      const body = await response.json().catch(() => null)
      thongBao = body?.detail ?? body?.message ?? body?.thongBao ?? (response.status === 403 ? 'Bạn không có quyền thực hiện chức năng này.' : thongBao)
    }
    throw new Error(thongBao)
  }
  if (response.status === 204) return null as T
  return response.json() as Promise<T>
}
async function get<T>(path: string, signal?: AbortSignal): Promise<T> {
  return docJson(await fetch(url + path, { credentials: 'same-origin', cache: 'no-store', signal }))
}
async function post<T>(path: string, data?: unknown): Promise<T> {
  return docJson(await guiYeuCauGhi(url + path, { method: 'POST',
    ...(data === undefined ? {} : { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }) }))
}
export function layPhanCongCuaToi(signal?: AbortSignal): Promise<PhanCongCa[]> { return get('/phan-cong-cua-toi', signal) }
export function layPhienHienTai(signal?: AbortSignal): Promise<PhienThuNgan | null> { return get('/phien/hien-tai', signal) }
export function moPhien(idPhanCongCa: number, tienDauCa: number, maQr: string): Promise<PhienThuNgan> { return post('/phien/mo', { idPhanCongCa, tienDauCa, maQr, hanhDong: 'MO_PHIEN' }) }
export function vaoCa(idPhanCongCa: number, maQr: string): Promise<PhienThuNgan> { return post('/phien/mo', { idPhanCongCa, maQr, hanhDong: 'VAO_CA' }) }
export function dongPhien(idPhien: number, tienThucTe: number, maQr: string): Promise<PhienThuNgan> { return post('/phien/dong', { idPhien, tienThucTe, maQr, hanhDong: 'DONG_PHIEN' }) }
export function raCa(idPhien: number, maQr: string): Promise<PhienThuNgan> { return post('/phien/dong', { idPhien, maQr, hanhDong: 'RA_CA' }) }
export type TrangThaiDoiSoat = 'CHO_DOI_SOAT' | 'DA_DOI_SOAT'
export function layDanhSachDoiSoat(signal?: AbortSignal, trangThai: TrangThaiDoiSoat = 'CHO_DOI_SOAT'): Promise<PhienThuNgan[]> { return get('/doi-soat?' + new URLSearchParams({ trangThai }), signal) }
export function layChiTietDoiSoat(id: number): Promise<DoiSoatChiTiet> { return get(`/doi-soat/${id}`) }
export function xacNhanDoiSoat(id: number): Promise<PhienThuNgan> { return post(`/doi-soat/${id}`) }
