export type VaiTro = 'ADMIN' | 'MANAGER' | 'CASHIER'
export type BoLoc = { vaiTro: VaiTro; hoTen: string; tenChiNhanh: string | null; chiNhanh: {id: number; ten: string}[] }
export type TongHop = { soDon: number; soSanPham: number; tienHang: number; giamGia: number; doanhThu: number; tienMat: number; qr: number; khac: number }
export type DongDoanhSo = { khoa: string; ten: string; phu: string | null; idChiNhanh: number | null; soDon: number; soSanPham: number; tienHang: number; giamGia: number | null; doanhThu: number | null; tienMat: number | null; qr: number | null; khac: number | null }
export type Nhom = 'NGAY' | 'CHI_NHANH' | 'NHAN_VIEN' | 'PHIEN' | 'SAN_PHAM'
export type Trang<T> = { noiDung: T[]; tongSo: number; trang: number; kichThuoc: number }
export type BaoCaoDoanhSo = { tuNgay: string; denNgay: string; tongHop: TongHop; theoNgay: DongDoanhSo[]; bang: Trang<DongDoanhSo>; nhom: Nhom }
export type HoaDonGanDay = { id: number; soHoaDon: string; thoiGian: string; tenThuNgan: string; tenChiNhanh: string; phuongThuc: string; doanhThu: number }
export type CanhBao = { phienDangMo: number; choDoiSoat: number; lechQuyChuaDoiSoat: number; sapHet: number; hetHang: number; dieuChuyenChoDuyet: number; dieuChuyenDangVanChuyen: number; dieuChuyenChoXuLy: number }
export type PhienCaNhan = { idPhien: number; tenCa: string; tenChiNhanh: string; vaoCa: string; thuNganChinh: boolean; doanhSoCaNhan: TongHop }
export type TongQuan = { nguoiDung: BoLoc; ngay: string; capNhat: string; homNay: TongHop; homQua: TongHop; bayNgay: DongDoanhSo[]; noiBat: DongDoanhSo[]; hoaDonGanDay: HoaDonGanDay[]; canhBao: CanhBao | null; phienCaNhan: PhienCaNhan | null }
export type TonKhoDong = { idChiNhanh: number; tenChiNhanh: string; maHang: number; tonHienCo: number; daGiu: number; khaDung: number; sapHet: number; hetHang: number }
export type BienDongDong = { idChiNhanh: number; tenChiNhanh: string; loai: string; soLan: number; tang: number; giam: number; rong: number }
export type DieuChuyenDong = { trangThai: string; soPhieu: number }
export type BaoCaoKho = { tonHienTai: TonKhoDong[]; bienDong: BienDongDong[]; dieuChuyen: DieuChuyenDong[] }
export type PhienDong = { idPhien: number; ngayLamViec: string; tenChiNhanh: string; tenThuNgan: string; trangThai: string; thoiGianDong: string; tienDuKien: number | null; tienThucTe: number | null; chenhLech: number | null; nguoiDoiSoat: string | null; thoiGianDoiSoat: string | null }
export type DoiSoatTong = { soPhien: number; choDoiSoat: number; daDoiSoat: number; soPhienLech: number; tongThieu: number; tongThua: number; chenhLechRong: number }
export type BaoCaoDoiSoat = { tongHop: DoiSoatTong; bang: Trang<PhienDong> }
export type Ky = { tuNgay: string; denNgay: string; idChiNhanh: string }
export type LocDoanhSo = Ky & { nhom: Nhom; sapXep: string; trang: number; kichThuoc: number }
export type LocDoiSoat = Ky & { trangThai: string; sapXep: string; trang: number; kichThuoc: number }

async function get<T>(path: string, args: Record<string, string | number> = {}, signal?: AbortSignal): Promise<T> {
  const q = new URLSearchParams()
  for (const [k,v] of Object.entries(args)) if (v !== '') q.set(k,String(v))
  const response = await fetch('/api/bao-cao-pos' + path + (q.toString() ? '?' + q.toString() : ''), { credentials: 'same-origin', cache: 'no-store', signal })
  if (!response.ok) {
    const b = await response.json().catch(() => null)
    throw new Error(response.status === 401 ? 'Phiên đăng nhập đã hết hạn.' : response.status === 403 ? 'Không có quyền xem phạm vi báo cáo này.' : b?.detail || b?.message || b?.thongBao || 'Yêu cầu thất bại (HTTP ' + response.status + ').')
  }
  return response.json() as Promise<T>
}
export const layBoLocBaoCao = (signal?: AbortSignal) => get<BoLoc>('/bo-loc',{},signal)
export const layTongQuan = (idChiNhanh='',signal?: AbortSignal) => get<TongQuan>('/tong-quan',{idChiNhanh},signal)
export const layDoanhSo = (loc:LocDoanhSo,signal?:AbortSignal) => get<BaoCaoDoanhSo>('/doanh-so',loc,signal)
export const layBaoCaoKho = (loc:Ky,signal?:AbortSignal) => get<BaoCaoKho>('/kho',loc,signal)
export const layBaoCaoDoiSoat = (loc:LocDoiSoat,signal?:AbortSignal) => get<BaoCaoDoiSoat>('/doi-soat',loc,signal)
