import CanhBaoLoi from '../../components/CanhBaoLoi'
import PhanTrang, { usePhanTrang, mocThoiGian } from '../../components/PhanTrang'

import { useCallback, useEffect, useState } from 'react'
import { Link, useSearchParams } from 'react-router-dom'
import {
  CheckCircle2,
  ClipboardCheck,
  Eye,
  RefreshCw,
  Filter,
  ReceiptText,
} from 'lucide-react'
import {
  layChiTietDoiSoat,
  layDanhSachDoiSoat,
  xacNhanDoiSoat,
  type DoiSoatChiTiet,
  type PhienThuNgan,
  type TrangThaiDoiSoat,
} from './caThuNganApi'

const tienViet = new Intl.NumberFormat('vi-VN', {
  style: 'currency',
  currency: 'VND',
  maximumFractionDigits: 0,
})

function hienTien(tien: number | null) {
  return tien === null ? '—' : tienViet.format(tien)
}

function tenCa(value: string) {
  const ten: Record<string, string> = {
    SANG: 'Ca sáng',
    CHIEU: 'Ca chiều',
    TOI: 'Ca tối',
  }
  return ten[value] ?? value
}

function loiTu(error: unknown) {
  return error instanceof Error ? error.message : 'Có lỗi xảy ra.'
}

export default function DoiSoatCaPage() {
  const [params,setParams] = useSearchParams()
  const [moLoc,setMoLoc] = useState(false)
  const [tuKhoa,setTuKhoa] = useState('')
  const [locChiNhanh,setLocChiNhanh] = useState('')
  const [locLech,setLocLech] = useState(false)
  const [danhSach, setDanhSach] = useState<PhienThuNgan[]>([])
  const [chiTiet, setChiTiet] = useState<DoiSoatChiTiet | null>(null)
  const [dangTai, setDangTai] = useState(true)
  const [dangTaiChiTiet, setDangTaiChiTiet] = useState(false)
  const [dangXuLy, setDangXuLy] = useState(false)
  const [loi, setLoi] = useState('')
  const [thongBao, setThongBao] = useState('')
  const [trangThai, setTrangThai] = useState<TrangThaiDoiSoat>(()=>params.get('trangThai')==='DA_DOI_SOAT'?'DA_DOI_SOAT':'CHO_DOI_SOAT')
  const [idLocNhanVien,setIdLocNhanVien] = useState<number | null>(null)

  const taiDanhSach = useCallback(async (signal?: AbortSignal) => {
    const duLieu = await layDanhSachDoiSoat(signal,trangThai)

    if (!signal?.aborted) {
      setDanhSach(duLieu)
    }
  }, [trangThai])

  useEffect(() => {
    const controller = new AbortController()

    async function khoiTao() {
      try {
        await taiDanhSach(controller.signal)
      } catch (error) {
        if (!controller.signal.aborted) setLoi(loiTu(error))
      } finally {
        if (!controller.signal.aborted) setDangTai(false)
      }
    }

    void khoiTao()
    return () => controller.abort()
  }, [taiDanhSach])

  useEffect(() => {
    const id=Number(params.get('idPhien'))
    if (!Number.isSafeInteger(id) || id<=0) return
    let huy=false
    setTrangThai(params.get('trangThai')==='DA_DOI_SOAT'?'DA_DOI_SOAT':'CHO_DOI_SOAT')
    setDangTaiChiTiet(true);setIdLocNhanVien(null);setChiTiet(null)
    layChiTietDoiSoat(id).then(d=>{
      if(!huy){setChiTiet(d);if(d.phien.trangThai==='CHO_DOI_SOAT'||d.phien.trangThai==='DA_DOI_SOAT')setTrangThai(d.phien.trangThai)}
    }).catch(e=>{if(!huy)setLoi(loiTu(e))}).finally(()=>{if(!huy)setDangTaiChiTiet(false)})
    return()=>{huy=true}
  },[params])

  async function lamMoi() {
    setDangTai(true)
    setLoi('')
    setThongBao('')

    try {
      await taiDanhSach()
      setChiTiet(null)
    } catch (error) {
      setLoi(loiTu(error))
    } finally {
      setDangTai(false)
    }
  }

  async function xemChiTiet(phien: PhienThuNgan) {
    setDangTaiChiTiet(true)
    setIdLocNhanVien(null)
    setLoi('')
    setChiTiet(null)

    try {
      const ketQua = await layChiTietDoiSoat(phien.id)
      setChiTiet(ketQua)
    } catch (error) {
      setLoi(loiTu(error))
    } finally {
      setDangTaiChiTiet(false)
    }
  }

  async function xacNhan() {
    if (!chiTiet || dangXuLy || chiTiet.phien.trangThai !== "CHO_DOI_SOAT") return

    const phien = chiTiet.phien

    if (!window.confirm(
      `Xác nhận đã kiểm tra và đối soát phiên #${phien.id}?
Chênh lệch quỹ: ${hienTien(phien.tienChenhLech)}. Kết quả kiểm đếm vẫn được lưu.`
    )) {
      return
    }

    setDangXuLy(true)
    setLoi('')
    setThongBao('')

    try {
      await xacNhanDoiSoat(phien.id)

      setDanhSach((cu) => cu.filter((item) => item.id !== phien.id))
      setChiTiet(null)
      setThongBao(`Đã xác nhận đối soát phiên #${phien.id}.`)
    } catch (error) {
      setLoi(loiTu(error))
    } finally {
      setDangXuLy(false)
    }
  }

  const giaoDichLoc = (chiTiet?.giaoDich ?? []).filter(g => idLocNhanVien===null || g.idNguoiBan===idLocNhanVien)
  const trangGiaoDich = usePhanTrang(giaoDichLoc, [{value:"ma",label:"Mã hóa đơn",lay:x=>x.soHoaDon},{value:"tien",label:"Số tiền cao nhất",lay:x=>x.soTien,giam:true},{value:"pt",label:"Phương thức",lay:x=>x.phuongThuc}],String(chiTiet?.phien.id??"")+":"+String(idLocNhanVien??"all"))
  const dsLoc=danhSach.filter(p=>(!locChiNhanh||p.tenChiNhanh===locChiNhanh)&&(!locLech||(p.tienChenhLech!==null&&p.tienChenhLech!==0))&&(!tuKhoa.trim()||[String(p.id),p.tenThuNgan,p.tenChiNhanh,p.ngayLamViec,p.loaiCa].some(v=>v.toLowerCase().includes(tuKhoa.trim().toLowerCase()))))
  const phanTrang = usePhanTrang(dsLoc, [{value:"moi",label:"Đóng ca mới nhất",lay:x=>mocThoiGian(x.thoiGianDong),giam:true},{value:"cu",label:"Đóng ca cũ nhất",lay:x=>mocThoiGian(x.thoiGianDong)},{value:"ten",label:"Thu ngân A–Z",lay:x=>x.tenThuNgan},{value:"lech",label:"Chênh lệch lớn nhất",lay:x=>Math.abs(x.tienChenhLech??0),giam:true}],trangThai+":"+tuKhoa+":"+locChiNhanh+":"+String(locLech))

  return (
    <section className="w-100 p-3 p-md-4 text-start">
      <div className="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-4">
        <div>
          <h1 className="h3 fw-bold mb-1">Đối soát ca thu ngân</h1>
          <p className="text-secondary mb-0">
            Kiểm tra và xác nhận kết quả cuối phiên
          </p>
        </div>

        <button
          type="button"
          className="btn btn-outline-secondary d-flex align-items-center gap-2"
          onClick={() => void lamMoi()}
          disabled={dangTai || dangTaiChiTiet || dangXuLy}
        >
          <RefreshCw size={16} /> Làm mới
        </button>
      </div>

      {loi && <CanhBaoLoi noiDung={loi} onDong={() => setLoi('')} />}

      {!loi && thongBao && <CanhBaoLoi loai="thanh-cong" noiDung={thongBao} onDong={() => setThongBao('')} />}

      <div className="btn-group mb-3" role="group" aria-label="Trạng thái đối soát">
        {([{id:'CHO_DOI_SOAT',ten:'Chờ đối soát'},{id:'DA_DOI_SOAT',ten:'Đã đối soát'}] as const).map(tab=>
          <button type="button" key={tab.id} className={'btn '+(trangThai===tab.id?'btn-primary':'btn-outline-primary')}
            disabled={dangTai||dangTaiChiTiet||dangXuLy} onClick={()=>{if(trangThai!==tab.id){setDangTai(true);setLoi('');setThongBao('');setChiTiet(null);setDanhSach([]);setIdLocNhanVien(null);setParams({trangThai:tab.id});setTrangThai(tab.id)}}}>{tab.ten}</button>
        )}
      </div>
      <div className="d-flex align-items-center justify-content-between flex-wrap gap-2 mb-3">
        <button className="btn btn-outline-primary" onClick={()=>setMoLoc(x=>!x)}><Filter size={16} className="me-1"/>{moLoc?'Thu gọn bộ lọc':'Bộ lọc'}</button>
        <Link to="/bao-cao?tab=DOI_SOAT" className="btn btn-outline-secondary">Báo cáo đối soát</Link>
      </div>
      {moLoc&&<div className="card border-0 shadow-sm mb-3"><div className="card-body row g-3 align-items-end">
        <div className="col-md-5"><label className="form-label">Tìm phiên</label><input className="form-control" placeholder="Mã phiên, thu ngân, ngày..." value={tuKhoa} onChange={e=>setTuKhoa(e.target.value)}/></div>
        <div className="col-md-4"><label className="form-label">Chi nhánh</label><select className="form-select" value={locChiNhanh} onChange={e=>setLocChiNhanh(e.target.value)}><option value="">Tất cả</option>{Array.from(new Set(danhSach.map(p=>p.tenChiNhanh))).map(c=><option key={c}>{c}</option>)}</select></div>
        <div className="col-md-3"><label className="form-check"><input type="checkbox" className="form-check-input" checked={locLech} onChange={e=>setLocLech(e.target.checked)}/> Chỉ phiên lệch quỹ</label><button className="btn btn-sm btn-outline-secondary mt-2" onClick={()=>{setTuKhoa('');setLocChiNhanh('');setLocLech(false)}}>Xóa lọc</button></div>
      </div></div>}
      {dangTai && <div className="text-secondary mb-3">Đang tải danh sách phiên…</div>}
      <div className="row g-3">
        <div className="col-12 col-xl-5">
          <div className="bg-white border rounded-3">
            <div className="p-3 border-bottom d-flex justify-content-between">
              <h2 className="h6 fw-bold mb-0">
                <ClipboardCheck size={17} className="me-2" />
                {trangThai === "CHO_DOI_SOAT" ? "Phiên chờ đối soát" : "Lịch sử phiên đã đối soát"}
              </h2>
              <span className={"badge text-bg-"+(trangThai==="CHO_DOI_SOAT"?"warning":"success")}>
                {dsLoc.length}
              </span>
            </div>

            <PhanTrang {...phanTrang} busy={dangTai} />
            {dangTai ? <div className="p-4 text-secondary">Đang tải…</div> : dsLoc.length === 0 ? (
              <div className="text-center text-secondary p-4">
                {trangThai==="CHO_DOI_SOAT"?"Không có phiên chờ đối soát phù hợp.":"Không có phiên đã đối soát phù hợp."}
              </div>
            ) : (
              <div className="list-group list-group-flush">
                {phanTrang.danhSach.map((phien) => (
                  <button
                    type="button"
                    key={phien.id}
                    className={`list-group-item list-group-item-action text-start p-3 ${
                      chiTiet?.phien.id === phien.id ? 'active' : ''
                    }`}
                    onClick={() => void xemChiTiet(phien)}
                    disabled={dangTaiChiTiet || dangXuLy}
                  >
                    <div className="d-flex justify-content-between align-items-center">
                      <strong>Phiên #{phien.id}</strong>
                      <Eye size={16} />
                    </div>

                    <div className="small mt-2">
                      {phien.tenThuNgan}
                    </div>

                    <div className={`small ${
                      chiTiet?.phien.id === phien.id
                        ? 'text-white-50' : 'text-secondary'
                    }`}>
                      {phien.tenChiNhanh}
                    </div>

                    <div className="d-flex justify-content-between mt-2 small">
                      <span>{tenCa(phien.loaiCa)}</span>
                      <span className="fw-semibold">
                        {hienTien(phien.tienChenhLech)}
                      </span>
                    </div>
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>

        <div className="col-12 col-xl-7">
          <div className="bg-white border rounded-3 p-3 p-md-4">
            {dangTaiChiTiet ? (
              <div className="text-secondary py-4 text-center">
                Đang tải chi tiết phiên…
              </div>
            ) : !chiTiet ? (
              <div className="text-secondary text-center py-5">
                <Eye size={32} className="mb-3" />
                <p className="mb-0">
                  Chọn một phiên bên trái để xem chi tiết đối soát.
                </p>
              </div>
            ) : (
              <>
                <div className="d-flex justify-content-between align-items-start flex-wrap gap-2 mb-4">
                  <div>
                    <span className={"badge mb-2 text-bg-"+(chiTiet.phien.trangThai==="DA_DOI_SOAT"?"success":"warning")}>
                      {chiTiet.phien.trangThai==="DA_DOI_SOAT"?"Đã đối soát":"Chờ đối soát"}
                    </span>
                    <h2 className="h5 fw-bold mb-1">
                      Phiên thu ngân #{chiTiet.phien.id}
                    </h2>
                    <div className="small text-secondary">
                      {chiTiet.phien.tenChiNhanh}
                    </div>
                  </div>

                  <div className="small text-secondary">
                    {chiTiet.phien.ngayLamViec}
                  </div>
                </div>

                <div className="row g-3 mb-4">
                  <div className="col-6">
                    <div className="small text-secondary">Thu ngân chính</div>
                    <div className="fw-semibold">
                      {chiTiet.phien.tenThuNgan}
                    </div>
                  </div>
                  <div className="col-6">
                    <div className="small text-secondary">Ca làm việc</div>
                    <div className="fw-semibold">
                      {tenCa(chiTiet.phien.loaiCa)}
                    </div>
                  </div>
                  <div className="col-6">
                    <div className="small text-secondary">Mở phiên</div>
                    <div>{chiTiet.phien.thoiGianMo}</div>
                  </div>
                  <div className="col-6">
                    <div className="small text-secondary">Đóng phiên</div>
                    <div>{chiTiet.phien.thoiGianDong ?? '—'}</div>
                  </div>
                </div>

                <h3 className="h6 fw-bold mb-3">Đối chiếu tiền</h3>

                <div className="table-responsive">
                  <table className="table table-sm align-middle">
                    <tbody>
                      <tr>
                        <td>Tiền mặt đầu ca</td>
                        <td className="text-end">
                          {hienTien(chiTiet.phien.tienDauCa)}
                        </td>
                      </tr>
                      <tr>
                        <td>Doanh thu tiền mặt</td>
                        <td className="text-end">
                          {hienTien(chiTiet.phien.doanhThuTienMat)}
                        </td>
                      </tr>
                      <tr>
                        <td>Doanh thu QR</td>
                        <td className="text-end">
                          {hienTien(chiTiet.phien.doanhThuQr)}
                        </td>
                      </tr>
                      <tr>
                        <td>Tiền mặt dự kiến</td>
                        <td className="text-end fw-semibold">
                          {hienTien(chiTiet.phien.tienDuKienCuoiCa)}
                        </td>
                      </tr>
                      <tr>
                        <td>Tiền mặt thực tế</td>
                        <td className="text-end fw-semibold">
                          {hienTien(chiTiet.phien.tienThucTe)}
                        </td>
                      </tr>
                      <tr>
                        <td className="fw-bold">Chênh lệch</td>
                        <td className={`text-end fw-bold ${
                          (chiTiet.phien.tienChenhLech ?? 0) === 0
                            ? 'text-success' : 'text-danger'
                        }`}>
                          {hienTien(chiTiet.phien.tienChenhLech)}
                        </td>
                      </tr>
                    </tbody>
                  </table>
                </div>

                <h3 className="h6 fw-bold mt-4 mb-3">Doanh số nhân viên trong phiên</h3>
                <div className="table-responsive">
                  <table className="table table-sm table-bordered align-middle">
                    <thead className="table-light"><tr><th>Nhân viên</th><th>Đơn</th><th className="text-end">Tiền mặt</th><th className="text-end">QR</th><th className="text-end">Tổng</th></tr></thead>
                    <tbody>{(chiTiet.doanhSoNhanVien ?? []).map(n => <tr key={n.idNhanVien}>
                      <td><button type="button" className="btn btn-link p-0 text-start" onClick={()=>setIdLocNhanVien(n.idNhanVien)}>{n.tenNhanVien}</button>{n.laThuNganChinh && <div className="small text-secondary">Thu ngân chính</div>}</td>
                      <td>{n.soHoaDon}</td><td className="text-end text-nowrap">{hienTien(n.doanhThuTienMat)}</td><td className="text-end text-nowrap">{hienTien(n.doanhThuQr)}</td><td className="text-end fw-semibold text-nowrap">{hienTien(n.doanhThu)}</td>
                    </tr>)}</tbody>
                  </table>
                </div>
                <label htmlFor="loc-nhan-vien-doi-soat" className="form-label mt-2">Lọc hóa đơn theo nhân viên</label>
                <select id="loc-nhan-vien-doi-soat" className="form-select" value={idLocNhanVien??''} onChange={e=>setIdLocNhanVien(e.target.value?Number(e.target.value):null)}>
                  <option value="">Tất cả nhân viên</option>
                  {(chiTiet.doanhSoNhanVien ?? []).map(n=><option key={n.idNhanVien} value={n.idNhanVien}>{n.tenNhanVien} (#{n.idNhanVien})</option>)}
                </select>

                <div className="d-flex justify-content-between align-items-center mb-3 mt-4">
                  <h3 className="h6 fw-bold mb-0">Hóa đơn trong phiên</h3>
                  <Link className="btn btn-sm btn-outline-primary" to={'/lich-su-ban-hang?idPhien='+chiTiet.phien.id+(idLocNhanVien?'&idThuNgan='+idLocNhanVien:'')}><ReceiptText size={16} className="me-1"/>Lịch sử hóa đơn</Link>
                  <span className="badge text-bg-secondary">
                    {giaoDichLoc.length} hóa đơn
                  </span>
                </div>

                <div className="table-responsive">
                  <PhanTrang {...trangGiaoDich} busy={dangTaiChiTiet}/><table className="table table-sm table-bordered align-middle">
                    <thead className="table-light">
                      <tr>
                        <th>Số hóa đơn</th><th>Người lập</th>
                        <th>Phương thức</th>
                        <th className="text-end">Số tiền</th><th>Thanh toán</th>
                      </tr>
                    </thead>
                    <tbody>
                      {trangGiaoDich.danhSach.map((gd) => (
                        <tr key={gd.soHoaDon}>
                          <td><Link to={'/lich-su-ban-hang?idPhien='+chiTiet.phien.id+'&tuKhoa='+encodeURIComponent(gd.soHoaDon)}>{gd.soHoaDon}</Link></td><td>{gd.tenNguoiBan}</td>
                          <td>
                            {gd.phuongThuc === 'QR'
                              ? 'QR' : gd.phuongThuc === 'TIEN_MAT'
                                ? 'Tiền mặt' : '—'}
                          </td>
                          <td className="text-end text-nowrap">
                            {hienTien(gd.soTien)}
                          </td><td><span className={'badge '+(gd.trangThai==='DA_XAC_NHAN'?'text-bg-success':'text-bg-secondary')}>{gd.trangThai==='DA_XAC_NHAN'?'Đã xác nhận':'Chưa xác nhận'}</span></td>
                        </tr>
                      ))}
                      {giaoDichLoc.length === 0 && (
                        <tr>
                          <td colSpan={5} className="text-center text-secondary">
                            Không có hóa đơn.
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>

                {chiTiet.phien.trangThai === "CHO_DOI_SOAT" && <div className="d-flex justify-content-end mt-4">
                  <button
                    type="button"
                    className="btn btn-success"
                    disabled={dangXuLy}
                    onClick={() => void xacNhan()}
                  >
                    <CheckCircle2 size={17} className="me-2" />
                    {dangXuLy ? 'Đang xác nhận…' : 'Xác nhận đối soát'}
                  </button>
                </div>}
              </>
            )}
          </div>
        </div>
      </div>
    </section>
  )
}
