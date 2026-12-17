import { useCallback, useEffect, useRef, useState } from 'react'
import { Bell, CheckCheck, RefreshCw, X } from 'lucide-react'
import { layThongBao, danhDauDaDoc, danhDauTatCa, type DanhSachThongBao } from './thongBaoClient'


export default function ChuongThongBao({ idTaiKhoan }: { idTaiKhoan: number }) {
  return <ChuongTheoTaiKhoan key={idTaiKhoan}/>
}
function ChuongTheoTaiKhoan() {
  const [mo,setMo]=useState(false), [data,setData]=useState<DanhSachThongBao>({danhSach:[],soChuaDoc:0})
  const [loi,setLoi]=useState(''), [dangTai,setDangTai]=useState(false), [dangGhi,setDangGhi]=useState(false)
  const ref=useRef<HTMLDivElement>(null), request=useRef<AbortController|null>(null)
  const ghi=useRef(false), alive=useRef(false), trigger=useRef<HTMLButtonElement>(null)
  const tai=useCallback(async (quiet=false)=>{
    if (!alive.current || ghi.current) return
    request.current?.abort()
    const c=new AbortController();request.current=c
    if(!quiet)setDangTai(true)
    try { const next=await layThongBao(c.signal); if(!c.signal.aborted&&alive.current){setData(next);setLoi('')} }
    catch(e){if(!c.signal.aborted&&alive.current)setLoi(e instanceof Error?e.message:'Không tải được thông báo.')}
    finally{if(!c.signal.aborted&&alive.current)setDangTai(false)}
  },[])
  useEffect(()=>{alive.current=true;void tai();const t=window.setInterval(()=>{if(document.visibilityState==='visible')void tai(true)},30000);return()=>{alive.current=false;window.clearInterval(t);request.current?.abort()}},[tai])
  useEffect(()=>{if(!mo)return;function outside(e:MouseEvent){if(!ref.current?.contains(e.target as Node))setMo(false)}function key(e:KeyboardEvent){if(e.key==='Escape'){setMo(false);trigger.current?.focus()}}document.addEventListener('mousedown',outside);document.addEventListener('keydown',key);return()=>{document.removeEventListener('mousedown',outside);document.removeEventListener('keydown',key)}},[mo])
  async function doc(id?:number){
    if(ghi.current)return
    ghi.current=true;request.current?.abort();setDangGhi(true);setDangTai(false);setLoi('')
    try {if(id===undefined)await danhDauTatCa();else await danhDauDaDoc(id);ghi.current=false;await tai()}
    catch(e){if(alive.current)setLoi(e instanceof Error?e.message:'Không thể đánh dấu đã đọc.')}
    finally{ghi.current=false;if(alive.current)setDangGhi(false)}
  }
  return <div ref={ref} className="position-relative flex-shrink-0 text-start">
    <button ref={trigger} type="button" className="btn btn-light position-relative rounded-circle" aria-label={`Thông báo, ${data.soChuaDoc} chưa đọc`} aria-expanded={mo} onClick={()=>{setMo(v=>!v);if(!mo)void tai()}}><Bell size={20}/>{data.soChuaDoc>0&&<span className="position-absolute top-0 start-100 translate-middle badge rounded-pill bg-danger">{data.soChuaDoc>99?'99+':data.soChuaDoc}</span>}</button>
    {mo&&<div className="position-absolute end-0 mt-2 bg-white border rounded-3 shadow text-body" style={{width:'min(380px, calc(100vw - 24px))',zIndex:1080}}>
      <div className="d-flex align-items-center gap-2 justify-content-between p-3 border-bottom"><strong>Thông báo</strong><span className="small text-secondary">{data.soChuaDoc} chưa đọc</span><button type="button" className="btn btn-sm btn-light" aria-label="Đóng" onClick={()=>setMo(false)}><X size={16}/></button></div>
      {loi&&<p className="small text-danger px-3 mt-2 mb-1" role="alert">{loi}</p>}
      <div style={{maxHeight:'min(420px, 55vh)',overflowY:'auto'}}>
        {dangTai&&data.danhSach.length===0?<p className="p-3 mb-0 text-secondary">Đang tải...</p>:!loi&&data.danhSach.length===0?<p className="p-3 mb-0 text-secondary">Chưa có thông báo.</p>:data.danhSach.map(n=><div key={n.id} className={`p-3 border-bottom ${n.daDoc?'':'bg-primary bg-opacity-10'}`}><div className="d-flex justify-content-between gap-2"><strong className="small">{n.tieuDe}</strong>{!n.daDoc&&<span className="text-primary" aria-label="Chưa đọc">●</span>}</div><div className="small mt-1 text-break">{n.noiDung}</div><div className="small text-secondary mt-1">{new Date(n.thoiGian).toLocaleString('vi-VN')} · {n.loai}</div>{!n.daDoc&&<button type="button" className="btn btn-link btn-sm p-0 mt-1" disabled={dangGhi} onClick={()=>void doc(n.id)}>Đánh dấu đã đọc</button>}</div>)}
      </div>
      <div className="p-2 d-flex flex-wrap justify-content-between gap-1"><button type="button" className="btn btn-sm btn-outline-secondary" disabled={dangTai||dangGhi} onClick={()=>void tai()}><RefreshCw size={14}/> Làm mới</button><button type="button" className="btn btn-sm btn-outline-primary" disabled={dangGhi||data.soChuaDoc===0} onClick={()=>void doc()}><CheckCheck size={14}/> Đọc tất cả</button></div>
      <div className="small text-secondary px-3 pb-2">Tự cập nhật mỗi 30 giây · Tối đa 100 thông báo, ưu tiên chưa đọc.</div>
    </div>}
  </div>
}
