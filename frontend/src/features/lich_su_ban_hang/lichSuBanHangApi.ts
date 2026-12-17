export type LuaChon = { id: number; ten: string }
export type BoLoc = { vaiTro: 'ADMIN' | 'MANAGER' | 'CASHIER'; chiNhanh: LuaChon[]; thuNgan: LuaChon[] }
export type TongHop = { soDon: number; soSanPham: number; doanhThu: number }
export type Trang<T> = { noiDung: T[]; tongSo: number; trang: number; kichThuoc: number }
export type HoaDon = {
  id: number; soHoaDon: string; idPhien: number; idThuNgan: number; tenThuNgan: string
  tenChiNhanh: string; tenKhachHang: string; thoiGianTao: string; thoiGianHoanTat: string | null
  trangThai: string; phuongThuc: string | null; trangThaiThanhToan: string | null
  tongTienHang: number; tongGiamGia: number; tienPhaiThanhToan: number; daThanhToan: number | null
  tienKhachDua: number | null; tienTraLai: number | null; tenKhuyenMai: string | null; soSanPham: number
}
export type DongHoaDon = { idSanPham: number; maSanPham: string; tenSanPham: string; soLuong: number; donGia: number; thanhTien: number }
export type ChiTietHoaDon = { hoaDon: HoaDon; sanPham: DongHoaDon[] }
export type LichSu = { danhSach: Trang<HoaDon>; tongHop: TongHop }
export type NhanVien = { id: number; hoTen: string; tenDangNhap: string; soDienThoai: string | null; trangThai: string } & TongHop
export type LichLamViec = {
  idCa: number; ngayLamViec: string; tenCa: string; gioBatDau: string; gioKetThuc: string
  thuNganChinh: boolean; vaoCa: string | null; raCa: string | null; trangThaiPhien: string | null
}
export type ChiTietNhanVien = { nhanVien: NhanVien; lichLamViec: Trang<LichLamViec> }
export type LocHoaDon = {
  tuNgay: string; denNgay: string; tuKhoa: string; idChiNhanh: string; idThuNgan: string; idPhien: string
  phuongThuc: string; trangThai: string; trang: number; kichThuoc: number; sapXep: string
}
export type LocNhanVien = { tuNgay: string; denNgay: string; tuKhoa: string; trang: number; kichThuoc: number; sapXep: string }
type ThamSo = Record<string, string | number | undefined>
const url = '/api/lich-su-ban-hang'
async function get<T>(path: string, params: ThamSo = {}, signal?: AbortSignal): Promise<T> {
  const query = new URLSearchParams()
  for (const [key, val] of Object.entries(params)) {
    if (val !== undefined && val !== '') query.set(key, String(val))
  }
  const qs = query.toString()
  const response = await fetch(url + path + (qs ? '?' + qs : ''), { credentials: 'same-origin', cache: 'no-store', signal })
  if (!response.ok) {
    const data = await response.json().catch(() => null)
    throw new Error(response.status === 403 ? 'Bạn không có quyền thực hiện chức năng này.'
      : response.status === 401 ? 'Phiên đăng nhập đã hết hạn.'
      : data?.detail || data?.thongBao || data?.message || `Yêu cầu thất bại (HTTP ${response.status}).`)
  }
  return response.json() as Promise<T>
}
export const layBoLoc = (signal?: AbortSignal) => get<BoLoc>('/bo-loc', {}, signal)
export const layHoaDon = (loc: LocHoaDon, signal?: AbortSignal) => get<LichSu>('/hoa-don', loc, signal)
export const layChiTietHoaDon = (id: number, signal?: AbortSignal) => get<ChiTietHoaDon>(`/hoa-don/${id}`, {}, signal)
export const layNhanVien = (loc: LocNhanVien, signal?: AbortSignal) => get<Trang<NhanVien>>('/nhan-vien', loc, signal)
export const layChiTietNhanVien = (id: number, loc: Pick<LocNhanVien, 'tuNgay' | 'denNgay' | 'trang' | 'kichThuoc'>, signal?: AbortSignal) =>
  get<ChiTietNhanVien>(`/nhan-vien/${id}`, loc, signal)
