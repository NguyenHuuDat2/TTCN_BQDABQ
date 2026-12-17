import { guiYeuCauGhi } from '../dang_nhap/xacThucApi'
export type ChiNhanh = {id:number; ten_chi_nhanh:string}
export type Phieu = {id:number; ma_phieu:string; loai_phieu:string; trang_thai:string; id_chi_nhanh_xuat:number; id_chi_nhanh_nhan:number; ten_xuat:string; ten_nhan:string; id_nguoi_tao:number; ben_chiu_phi_de_xuat:string; id_admin_xac_nhan_chi_phi:number|null; ghi_chu:string|null; ly_do_tu_choi_huy:string|null; muc_do_uu_tien:string; ngay_mong_muon_nhan:string|null; thoi_gian_tao:string; thoi_gian_duyet:string|null; thoi_gian_xuat:string|null; thoi_gian_nhan:string|null; thoi_gian_hoan_tat:string|null}
export type Nguon = {id:number; ten_san_pham:string; ma_san_pham:string; ma_vach:string|null; don_vi_tinh:string; kho_minh:number; kho_doi_tac:number}
export type Dong = {id:number; id_san_pham:number; ten_san_pham:string; ma_san_pham:string; don_vi_tinh:string; so_luong_yeu_cau:number; so_luong_duyet:number|null; so_luong_xuat:number|null; so_luong_nhan:number|null; so_luong_hong:number|null; kha_dung_xuat:number; da_xu_ly_thieu:number; da_xu_ly_hong:number; ly_do_dieu_chinh_duyet:string|null; ghi_chu_kiem_nhan:string|null}
export type VanChuyen = {phuong_thuc_van_chuyen:string; ten_nguoi_van_chuyen:string|null; ten_don_vi_van_chuyen:string|null; phuong_tien:string|null; ma_van_don:string|null; trang_thai_thanh_toan_phi:string|null; ben_chiu_phi:string}
export type ChiPhi = {id:number; loai_chi_phi:string; so_tien_du_kien:number|null; so_tien_thuc_te:number|null; ghi_chu:string|null}
export type XacMinh = {id:number; idChiTiet:number; loai:string; phuongAn:string; soLuong:number; lyDo:string; bangChung:string; nguoi:string; daXuLy:boolean}
export type ChiTiet = {phieu:Phieu; chiTiet:Dong[]; vanChuyen:VanChuyen|null; chiPhi:ChiPhi[]; lichSu:{id:number; ho_ten:string; loai_thao_tac:string; noi_dung_thay_doi:string|null; thoi_gian_tao:string}[]; xacMinh:XacMinh[]; xuLy:{id:number;id_chi_tiet_dieu_chuyen:number;loai_chenh_lech:string;so_luong_xu_ly:number;phuong_an_xu_ly:string;ly_do:string;bang_chung:string|null;nguoi_xu_ly:string;nguoi_xac_minh:string;thoi_gian_xu_ly:string}[]}
export type KetQua = {id:number; thongBao:string}
const base='/api/dieu-chuyen'
async function doc<T>(r:Response):Promise<T>{if(!r.ok){const b=await r.json().catch(()=>null);throw new Error(`${b?.thongBao||b?.detail||b?.message||'Yêu cầu thất bại'} (HTTP ${r.status})`)}return r.json() as Promise<T>}
async function get<T>(path:string,signal?:AbortSignal){return doc<T>(await fetch(base+path,{credentials:'same-origin',cache:'no-store',signal}))}
export const chiNhanh= (signal?:AbortSignal)=>get<ChiNhanh[]>('/tuy-chon',signal)
export const nguonHang=(id:number,signal?:AbortSignal)=>get<Nguon[]>(`/nguon-hang?idChiNhanhDoiTac=${id}`,signal)
export const danhSach=(params:Record<string,string>,signal?:AbortSignal)=>get<{tong:number;danhSach:Phieu[];thongKe:{trang_thai:string;so_phieu:number}[];phi:{du_kien:number;thuc_te:number;so_khoan_da_ghi:number}}>('?'+new URLSearchParams(params),signal)
export const chiTiet=(id:number,signal?:AbortSignal)=>get<ChiTiet>(`/${id}`,signal)


export async function ghi(userId:number,path:string,payload:Record<string,unknown>={},method='POST'){
  const serialized=JSON.stringify(payload)
  const scope=`pos-dc-v2:${userId}:${method}:${path}`
  let previous:{payload:string;id:string}|null=null
  try{previous=JSON.parse(sessionStorage.getItem(scope)||'null') as {payload:string;id:string}|null}catch{/* storage unavailable */}
  const id=previous&&previous.payload===serialized?previous.id:crypto.randomUUID()
  try{sessionStorage.setItem(scope,JSON.stringify({payload:serialized,id}))}catch{/* server still protects state transitions */}
  const result=await doc<KetQua>(await guiYeuCauGhi(base+path,{method,headers:{'Content-Type':'application/json'},body:JSON.stringify({...payload,maYeuCau:id})}))
  try{sessionStorage.removeItem(scope)}catch{/* no-op */}
  return result
}

export type ThongBao = {id:number; tieu_de:string; noi_dung:string; id_doi_tuong_lien_quan:number|null; thoi_gian_tao:string; thoi_gian_da_doc:string|null}
export const thongBao=(signal?:AbortSignal)=>get<ThongBao[]>('/thong-bao',signal)
export async function daDoc(id:number){return doc<KetQua>(await guiYeuCauGhi(`${base}/thong-bao/${id}/da-doc`,{method:'PUT'}))}
