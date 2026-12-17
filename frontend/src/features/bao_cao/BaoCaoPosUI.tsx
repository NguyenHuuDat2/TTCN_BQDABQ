import { useState, type ReactNode } from 'react'
import { DieuHuongTrang, hienSo, tien, ngay } from '../lich_su_ban_hang/LichSuBanHangUI'
import type { DongDoanhSo, TongHop } from './baoCaoPosApi'

export const tenNhom: Record<string,string> = {NGAY:'Theo ngày',CHI_NHANH:'Theo chi nhánh',NHAN_VIEN:'Theo nhân viên',PHIEN:'Theo phiên thu ngân',SAN_PHAM:'Theo sản phẩm'}
export const tenTrangThai: Record<string,string> = {BAN_NHAP:'Bản nháp',CHO_DUYET:'Chờ duyệt',DA_DUYET:'Đã duyệt',DANG_VAN_CHUYEN:'Đang vận chuyển',CHO_XU_LY:'Chờ xử lý sai lệch',DA_NHAN:'Đã nhận',DA_TU_CHOI:'Đã từ chối',DA_HUY:'Đã hủy',CHO_DOI_SOAT:'Chờ đối soát',DA_DOI_SOAT:'Đã đối soát',DANG_MO:'Đang mở'}
export const tenPT=(s:string)=>s==='TIEN_MAT'?'Tiền mặt':s==='QR'?'QR':s
export function TheSoLieu({cards}:{cards:{label:string;value:ReactNode;sub?:ReactNode;icon?:ReactNode}[]}) {
  return <div className="row g-3 mb-3">{cards.map(c=><div key={c.label} className="col-12 col-sm-6 col-xl-3"><div className="card border-0 shadow-sm h-100"><div className="card-body">
    <div className="d-flex justify-content-between align-items-start gap-2"><div className="text-secondary small fw-medium">{c.label}</div>{c.icon&&<div className="text-primary bg-primary-subtle rounded-3 p-2">{c.icon}</div>}</div>
    <div className="fs-4 fw-bold mt-2 text-break">{c.value}</div>{c.sub&&<div className="small text-secondary mt-2">{c.sub}</div>}
  </div></div></div>)}</div>
}
export function SoLieuBanHang({data,sub}:{data:TongHop;sub?:ReactNode}){
  return <TheSoLieu cards={[{label:'Doanh thu đã xác nhận',value:tien(data.doanhThu),sub},{label:'Hóa đơn đã thanh toán',value:hienSo(data.soDon)},{label:'Sản phẩm bán ra',value:hienSo(data.soSanPham)},{label:'Giá trị đơn trung bình',value:data.soDon?tien(data.doanhThu/data.soDon):tien(0)}]}/>
}
export function ThanhToanSummary({data}:{data:TongHop}){
  const parts=[{ten:'Tiền mặt',value:data.tienMat,css:'bg-primary'},{ten:'QR đã ghi nhận',value:data.qr,css:'bg-success'},{ten:'Khác',value:data.khac,css:'bg-secondary'}]
  return <div className="card border-0 shadow-sm h-100"><div className="card-body"><h2 className="h6 fw-bold">Cơ cấu thanh toán</h2><div className="progress mt-4 mb-4" style={{height:12}} aria-label="Tỷ lệ phương thức thanh toán">{parts.map(p=><div key={p.ten} className={'progress-bar '+p.css} style={{width:(data.doanhThu>0?Math.max(0,p.value/data.doanhThu*100):0)+'%'}}/>)}</div>
  {parts.map(p=><div key={p.ten} className="d-flex justify-content-between align-items-center gap-2 border-bottom py-2"><span className="d-flex align-items-center gap-2"><span className={'rounded-circle '+p.css} style={{width:10,height:10}}/>{p.ten}</span><strong>{tien(p.value)}</strong></div>)}<div className="d-flex justify-content-between py-3"><span className="text-secondary">Tiền hàng / giảm giá</span><strong>{tien(data.tienHang)} / {tien(data.giamGia)}</strong></div><p className="small text-secondary mb-0">QR là giao dịch đã ghi nhận trong hệ thống, chưa phải đối chiếu ngân hàng.</p></div></div>
}
export function BieuDoDoanhThu({rows}:{rows:DongDoanhSo[]}){
  const max=Math.max(1,...rows.map(r=>r.doanhThu??0))
  const [active,setActive]=useState<string|null>(null)
  const selected=rows.find(r=>r.khoa===active)
  return <div className="card border-0 shadow-sm h-100"><div className="card-body">
    <div className="d-flex justify-content-between flex-wrap align-items-baseline mb-3"><h2 className="h6 fw-bold mb-0">Doanh thu theo ngày</h2><span className="small text-secondary">{selected?ngay(selected.khoa)+' · '+tien(selected.doanhThu):'Chọn cột để xem giá trị'}</span></div>
    <div className="overflow-auto"><div className="d-flex align-items-end gap-2 border-bottom pb-2" style={{height:190,minWidth:Math.max(280,rows.length*30)}}>
      {rows.map(r=><button type="button" key={r.khoa} aria-label={ngay(r.khoa)+': '+tien(r.doanhThu)} title={ngay(r.khoa)+': '+tien(r.doanhThu)} onClick={()=>setActive(r.khoa)} className="btn p-0 border-0 flex-fill d-flex flex-column align-items-center justify-content-end h-100" style={{minWidth:22}}>
        <span className={'d-block rounded-top w-75 '+(active===r.khoa?'bg-success':'bg-primary')} style={{height:Math.max(r.doanhThu?3:1,(r.doanhThu??0)/max*155),opacity:r.doanhThu?1:.25}}/><small className="text-secondary mt-1" style={{fontSize:10}}>{r.khoa.slice(8,10)}/{r.khoa.slice(5,7)}</small>
      </button>)}
    </div></div>
  </div></div>
}
export function BangLoc<T>({rows,columns,render,keyRow}:{rows:T[];columns:string[];render:(r:T)=>ReactNode;keyRow:(r:T)=>string}){
  const [trang,setTrang]=useState(0),[size,setSize]=useState(10)
  const p=Math.min(trang,Math.max(0,Math.ceil(rows.length/size)-1))
  return <div className="card border-0 shadow-sm"><div className="table-responsive"><table className="table table-hover align-middle mb-0"><thead className="table-light"><tr>{columns.map(c=><th key={c} className="text-nowrap">{c}</th>)}</tr></thead><tbody>
    {rows.slice(p*size,(p+1)*size).map(r=><tr key={keyRow(r)}>{render(r)}</tr>)}{rows.length===0&&<tr><td colSpan={columns.length} className="text-center text-secondary py-4">Không có dữ liệu.</td></tr>}
  </tbody></table></div><DieuHuongTrang trang={p} kichThuoc={size} tongSo={rows.length} onTrang={setTrang} onKichThuoc={n=>{setSize(n);setTrang(0)}}/></div>
}
export function taiCsv(ten:string,headers:string[],rows:(string|number|null)[][]){
  // Prevent spreadsheet formula injection in user-controlled string cells.
  const cell=(v:string|number|null)=>{let s=String(v??'');if(typeof v==='string'&&/^[\s\uFEFF]*[=+\-@\t\r\n]/.test(s))s="'"+s;return '"'+s.replace(/"/g,'""')+'"'}
  const csv='\uFEFF'+[headers,...rows].map(row=>row.map(cell).join(',')).join('\r\n')
  const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8;'}))
  const a=document.createElement('a');a.href=url;a.download=ten+'.csv';a.click();window.setTimeout(()=>URL.revokeObjectURL(url),1000)
}
