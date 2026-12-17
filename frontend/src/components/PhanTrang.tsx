import { useState } from 'react'

export type LuaChonSapXep<T> = { value: string; label: string; lay: (item: T) => string | number | null | undefined; giam?: boolean }
export const SO_DONG = [10, 20, 50, 100]
const collator = new Intl.Collator('vi', { numeric: true, sensitivity: 'base' })
export function mocThoiGian(v: string | null | undefined): number | null {
  if (!v) return null
  const m=v.match(/^(\d{2})\/(\d{2})\/(\d{4})(?:[ T](\d{2}):(\d{2})(?::(\d{2}))?)?$/)
  const t=m?new Date(Number(m[3]),Number(m[2])-1,Number(m[1]),Number(m[4]||0),Number(m[5]||0),Number(m[6]||0)).getTime():Date.parse(v)
  return Number.isFinite(t)?t:null
}
export function sapXepDuLieu<T>(ds: readonly T[], option: LuaChonSapXep<T> | undefined): T[] {
  if (!option) return [...ds]
  return [...ds].sort((a,b) => {
    const x = option.lay(a), y = option.lay(b)
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1
    const n = typeof x === 'number' && typeof y === 'number' ? x-y : collator.compare(String(x), String(y))
    return option.giam ? -n : n
  })
}
export function usePhanTrang<T>(ds: readonly T[], options: LuaChonSapXep<T>[], khoaLoc = '') {
  const [state, setState] = useState({ khoaLoc, trang: 0, kichThuoc: 10, sapXep: '' })
  if (state.khoaLoc !== khoaLoc) setState(s => ({...s,khoaLoc,trang:0}))
  const trangYeuCau = state.khoaLoc === khoaLoc ? state.trang : 0
  const tong = ds.length, soTrang = Math.max(1, Math.ceil(tong / state.kichThuoc))
  const trang = Math.max(0, Math.min(trangYeuCau, soTrang-1))
  const daSapXep = sapXepDuLieu(ds, options.find(o => o.value === state.sapXep))
  const danhSach = daSapXep.slice(trang*state.kichThuoc, (trang+1)*state.kichThuoc)
  return { danhSach, tong, trang, kichThuoc: state.kichThuoc, sapXep: state.sapXep, options: options.map(({value,label})=>({value,label})),
    onTrang: (v:number)=>setState(s=>({...s,khoaLoc,trang:v})),
    onKichThuoc: (v:number)=>setState(s=>({...s,khoaLoc,trang:0,kichThuoc:v})),
    onSapXep: (v:string)=>setState(s=>({...s,khoaLoc,trang:0,sapXep:v})) }
}
export type PropsPhanTrang = { tong: number; trang: number; kichThuoc: number; sapXep: string; options: {value:string;label:string}[]; onTrang:(v:number)=>void; onKichThuoc:(v:number)=>void; onSapXep:(v:string)=>void; busy?:boolean; chiNut?:boolean }
export default function PhanTrang({tong,trang,kichThuoc,sapXep,options,onTrang,onKichThuoc,onSapXep,busy=false,chiNut=false}:PropsPhanTrang) {
  const soTrang=Math.max(1,Math.ceil(tong/kichThuoc))
  const min=Math.max(0,Math.min(trang-2,soTrang-5)), max=Math.min(soTrang,min+5)
  return <div className="d-flex flex-wrap align-items-center justify-content-between gap-2 py-2 px-1 small" aria-label="Phân trang danh sách">
    {!chiNut&&<div className="d-flex align-items-center flex-wrap gap-2"><label className="d-flex gap-1 align-items-center">Hiển thị <select className="form-select form-select-sm w-auto" value={kichThuoc} disabled={busy} onChange={e=>onKichThuoc(Number(e.target.value))}>{SO_DONG.map(n=><option key={n} value={n}>{n}</option>)}</select> dòng</label><label className="d-flex gap-1 align-items-center">Sắp xếp <select className="form-select form-select-sm w-auto" value={sapXep} disabled={busy} onChange={e=>onSapXep(e.target.value)}><option value="">Mặc định</option>{options.map(o=><option key={o.value} value={o.value}>{o.label}</option>)}</select></label></div>}
    <span className="text-secondary" role="status">{busy?'Đang tải…':`Hiển thị ${tong&&trang*kichThuoc<tong?trang*kichThuoc+1:0}–${Math.min((trang+1)*kichThuoc,tong)} / ${tong} dòng`}</span>
    <nav className="d-flex flex-wrap gap-1" aria-label="Chuyển trang"><button type="button" className="btn btn-sm btn-outline-secondary" disabled={busy||trang<=0} onClick={()=>onTrang(0)} aria-label="Trang đầu">«</button><button type="button" className="btn btn-sm btn-outline-secondary" disabled={busy||trang<=0} onClick={()=>onTrang(trang-1)} aria-label="Trang trước">‹</button>{Array.from({length:max-min},(_,i)=>min+i).map(i=><button type="button" key={i} className={`btn btn-sm ${i===trang?'btn-primary':'btn-outline-secondary'}`} aria-current={i===trang?'page':undefined} disabled={busy} onClick={()=>onTrang(i)}>{i+1}</button>)}<button type="button" className="btn btn-sm btn-outline-secondary" disabled={busy||trang>=soTrang-1} onClick={()=>onTrang(trang+1)} aria-label="Trang sau">›</button><button type="button" className="btn btn-sm btn-outline-secondary" disabled={busy||trang>=soTrang-1} onClick={()=>onTrang(soTrang-1)} aria-label="Trang cuối">»</button></nav>
  </div>
}
