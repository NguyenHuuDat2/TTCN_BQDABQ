import { guiYeuCauGhi } from '../dang_nhap/xacThucApi'

export type TonKho = {
  id: number | null
  idChiNhanh: number
  tenChiNhanh: string
  idSanPham: number
  maSanPham: string
  maVach: string | null
  tenSanPham: string
  donViTinh: string
  giaBan: number
  soLuongHienCo: number
  soLuongDaGiu: number
  soLuongKhaDung: number
  soLuongDangVe: number
  nguongCanhBao: number | null
  thoiGianCapNhat: string | null
  trangThaiSanPham: string
}

export type BienDongKho = {
  id: number
  idTonKho: number
  tenChiNhanh: string
  maSanPham: string
  tenSanPham: string
  loaiBienDong: string
  soLuongThayDoi: number
  maChungTu: string | null
  lyDo: string | null
  tenNguoiThucHien: string | null
  thoiGianTao: string
}

export class LoiTonKho extends Error {
  public readonly status: number

  constructor(message: string, status: number) {
    super(message)
    this.name = 'LoiTonKho'
    this.status = status
  }
}

async function docJson<T>(response: Response): Promise<T> {
  if (!response.ok) {
    const body = await response.json().catch(() => null)
    const thongBaoMacDinh: Record<number, string> = {
      400: 'Dữ liệu gửi lên không hợp lệ.',
      401: 'Phiên đăng nhập đã hết hạn.',
      403: 'Không có quyền thực hiện hoặc yêu cầu CSRF không hợp lệ.',
      404: 'Không tìm thấy dữ liệu hoặc API.',
      409: 'Dữ liệu tồn kho bị xung đột.',
      500: 'Lỗi xử lý tại Backend.',
    }
    const thongBao = body?.thongBao || body?.detail || body?.message ||
      thongBaoMacDinh[response.status] || 'Yêu cầu thất bại.'
    throw new LoiTonKho(`${thongBao} (HTTP ${response.status})`, response.status)
  }
  return response.json() as Promise<T>
}

export async function layDanhSachTonKho(
  signal?: AbortSignal,
): Promise<TonKho[]> {
  const response = await fetch('/api/ton-kho', {
    credentials: 'same-origin',
    cache: 'no-store',
    signal,
  })
  return docJson<TonKho[]>(response)
}

export type LocLichSuKho = {
  idChiNhanh?: number
  tuLuc?: string
  denLuc?: string
  boQua?: number
  gioiHan?: number
  sapXep?: string
}

export async function layLichSuBienDong(
  signal?: AbortSignal,
  loc: LocLichSuKho = {},
): Promise<BienDongKho[]> {
  const query = new URLSearchParams()
  if (loc.idChiNhanh !== undefined) query.set('idChiNhanh', String(loc.idChiNhanh))
  if (loc.tuLuc) query.set('tuLuc', loc.tuLuc)
  if (loc.denLuc) query.set('denLuc', loc.denLuc)
  if (loc.boQua !== undefined) query.set('boQua', String(loc.boQua))
  if (loc.gioiHan !== undefined) query.set('gioiHan', String(loc.gioiHan))
  if (loc.sapXep) query.set('sapXep', loc.sapXep)
  const thamSo = query.toString()
  const response = await fetch(`/api/ton-kho/bien-dong${thamSo ? `?${thamSo}` : ''}`, {
    credentials: 'same-origin',
    cache: 'no-store',
    signal,
  })
  return docJson<BienDongKho[]>(response)
}

export type NhapKhoRequest = {
  idSanPham: number
  soLuong: number
  lyDo: string
}

export type NhapKhoResponse = {
  idTonKho: number
  soLuongHienCo: number
  maChungTu: string
}

export async function nhapKho(
  duLieu: NhapKhoRequest,
): Promise<NhapKhoResponse> {
  const response = await guiYeuCauGhi('/api/ton-kho/nhap-kho', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(duLieu),
  })
  return docJson<NhapKhoResponse>(response)
}

export type NhapKhoNhieuRequest = {
  maYeuCau: string
  lyDo: string
  sanPham: { idSanPham: number; soLuong: number }[]
}

export type NhapKhoNhieuResponse = {
  maChungTu: string
  soMatHang: number
  tongSoLuong: number
}

export async function nhapKhoNhieu(duLieu: NhapKhoNhieuRequest): Promise<NhapKhoNhieuResponse> {
  const response = await guiYeuCauGhi('/api/ton-kho/nhap-kho/nhieu-san-pham', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(duLieu),
  })
  return docJson<NhapKhoNhieuResponse>(response)
}

export type TrangBienDong = { danhSach: BienDongKho[]; tong: number }

export async function layTrangBienDong(signal: AbortSignal | undefined, loc: {
  idChiNhanh?: number; tuLuc?: string; denLuc?: string;
  trang: number; kichThuoc: number; sapXep: string
}): Promise<TrangBienDong> {
  const query = new URLSearchParams({ trang: String(loc.trang), kichThuoc: String(loc.kichThuoc), sapXep: loc.sapXep || 'MOI' })
  if (loc.idChiNhanh !== undefined) query.set('idChiNhanh', String(loc.idChiNhanh))
  if (loc.tuLuc) query.set('tuLuc', loc.tuLuc)
  if (loc.denLuc) query.set('denLuc', loc.denLuc)
  const response = await fetch(`/api/ton-kho/bien-dong/phan-trang?${query}`, { credentials: 'same-origin', cache: 'no-store', signal })
  const data = await docJson<TrangBienDong>(response)
  if (!Array.isArray(data?.danhSach) || typeof data?.tong !== 'number') {
    throw new Error('API phân trang lịch sử kho chưa được cập nhật. Hãy kiểm tra TonKhoController và khởi động lại Backend.')
  }
  return data
}
