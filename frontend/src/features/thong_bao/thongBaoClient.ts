import { guiYeuCauGhi } from '../dang_nhap/xacThucApi'
export type ThongBao = { id: number; tieuDe: string; noiDung: string; loai: string; thoiGian: string; daDoc: boolean; doiTuongLienQuan: string | null; idDoiTuongLienQuan: number | null }
export type DanhSachThongBao = { danhSach: ThongBao[]; soChuaDoc: number }
const base = '/api/thong-bao'
async function kiemTra(response: Response) {
  if (response.ok) return
  const body = await response.json().catch(()=>null)
  const macDinh: Record<number,string> = {401:'Phiên đăng nhập hết hạn',403:'Không có quyền hoặc CSRF chưa hợp lệ',404:'Không tìm thấy API hoặc thông báo',500:'Backend xử lý thông báo thất bại'}
  throw new Error(`${body?.thongBao || body?.detail || body?.message || macDinh[response.status] || 'Yêu cầu thất bại'} (HTTP ${response.status})`)
}
export async function layThongBao(signal?: AbortSignal): Promise<DanhSachThongBao> {
  const response = await fetch(`${base}/tong-hop`, { credentials: 'same-origin', cache:'no-store', signal })
  await kiemTra(response)
  const data: unknown = await response.json().catch(()=>{throw new Error('API thông báo không trả JSON. Kiểm tra proxy và Backend.')})
  if (!data || typeof data !== 'object' || !('danhSach' in data) || !Array.isArray(data.danhSach) || !('soChuaDoc' in data) || typeof data.soChuaDoc !== 'number') throw new Error('Dữ liệu API thông báo không đúng định dạng.')
  return data as DanhSachThongBao
}
export async function danhDauDaDoc(id: number) { await kiemTra(await guiYeuCauGhi(`${base}/${id}/da-doc`, {method:'PUT'})) }
export async function danhDauTatCa() { await kiemTra(await guiYeuCauGhi(`${base}/da-doc-tat-ca`, {method:'PUT'})) }
