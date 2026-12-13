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
    throw new Error(`${thongBao} (HTTP ${response.status})`)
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

export async function layLichSuBienDong(
  signal?: AbortSignal,
): Promise<BienDongKho[]> {
  const response = await fetch('/api/ton-kho/bien-dong', {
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
