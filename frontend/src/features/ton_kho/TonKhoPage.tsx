import { useOutletContext } from 'react-router-dom'
import type {
  TaiKhoanHienTai,
} from '../dang_nhap/xacThucApi'
import NhapKhoForm from './NhapKhoForm'
import { useEffect, useMemo, useRef, useState } from 'react'
import {
  AlertTriangle,
  Package,
  Plus,
  RefreshCw,
  Search,
  Warehouse,
  X,
} from 'lucide-react'
import {
  layDanhSachTonKho,
  layLichSuBienDong,
  type TonKho,
  type BienDongKho,
} from './tonKhoApi'

const hienTien = (value: number) =>
  new Intl.NumberFormat('vi-VN').format(value) + ' đ'

const hienThoiGian = (value: string) =>
  new Date(value).toLocaleString('vi-VN')

function loiTu(error: unknown) {
  return error instanceof Error
    ? error.message
    : 'Không tải được dữ liệu tồn kho.'
}

function tenBienDong(value: string) {
  const ten: Record<string, string> = {
    BAN_HANG: 'Bán hàng',
    DIEU_CHUYEN_XUAT: 'Xuất điều chuyển',
    DIEU_CHUYEN_NHAN: 'Nhận điều chuyển',
    NHAP_HANG: 'Nhập hàng',
    NHAP_KHO: 'Nhập kho',
    XUAT_DIEU_CHUYEN: 'Xuất điều chuyển',
    NHAN_DIEU_CHUYEN: 'Nhận điều chuyển',
  }

  return ten[value] ?? value
}

function trangThaiKho(item: TonKho) {
  if (item.soLuongHienCo <= 0) return 'Hết hàng'

  if (
    item.nguongCanhBao !== null &&
    item.soLuongHienCo <= item.nguongCanhBao
  ) {
    return 'Sắp hết'
  }

  return 'Còn hàng'
}

export default function TonKhoPage() {
  const taiKhoan = useOutletContext<TaiKhoanHienTai>()
  const [danhSach, setDanhSach] = useState<TonKho[]>([])
  const [bienDong, setBienDong] = useState<BienDongKho[]>([])
  const [dangTai, setDangTai] = useState(true)
  const [loi, setLoi] = useState('')
  const [tuKhoa, setTuKhoa] = useState('')
  const [idChiNhanh, setIdChiNhanh] = useState('ALL')
  const [chiXemCanhBao, setChiXemCanhBao] = useState(false)
  const [moNhapKho, setMoNhapKho] = useState(false)

  async function taiDuLieu(signal?: AbortSignal) {
    const [tonKho, lichSu] = await Promise.all([
      layDanhSachTonKho(signal),
      layLichSuBienDong(signal),
    ])

    if (!signal?.aborted) {
      setDanhSach(tonKho)
      setBienDong(lichSu)
      setLoi('')
    }
  }

  useEffect(() => {
    const controller = new AbortController()

    async function khoiTao() {
      try {
        await taiDuLieu(controller.signal)
      } catch (error) {
        if (!controller.signal.aborted) {
          setLoi(loiTu(error))
        }
      } finally {
        if (!controller.signal.aborted) {
          setDangTai(false)
        }
      }
    }

    void khoiTao()

    return () => controller.abort()
  }, [])

  async function lamMoi() {
    setDangTai(true)
    setLoi('')

    try {
      await taiDuLieu()
    } catch (error) {
      setLoi(loiTu(error))
    } finally {
      setDangTai(false)
    }
  }

  const chiNhanh = useMemo(() => {
    const map = new Map<number, string>()

    danhSach.forEach((item) => {
      map.set(item.idChiNhanh, item.tenChiNhanh)
    })

    return Array.from(map, ([id, tenChiNhanh]) => ({
      id,
      tenChiNhanh,
    }))
  }, [danhSach])

  // Admin xem toàn chuỗi: gom theo ID sản phẩm, không gom theo tên.
  const xemTongHop = taiKhoan.maVaiTro === 'ADMIN' && idChiNhanh === 'ALL'
  const danhSachTheoPhamVi = useMemo(() => danhSach.filter(item =>
    idChiNhanh === 'ALL' || item.idChiNhanh === Number(idChiNhanh)
  ), [danhSach, idChiNhanh])

  const nhomSanPham = useMemo(() => {
    const map = new Map<number, TonKho[]>()
    danhSachTheoPhamVi.forEach(item => {
      const nhom = map.get(item.idSanPham) ?? []
      nhom.push(item)
      map.set(item.idSanPham, nhom)
    })
    return Array.from(map.values()).map(chiTiet => ({
      sanPham: chiTiet[0],
      chiTiet,
      tongTon: chiTiet.reduce((tong, item) => tong + item.soLuongHienCo, 0),
      soHet: chiTiet.filter(item => trangThaiKho(item) === 'Hết hàng').length,
      soSapHet: chiTiet.filter(item => trangThaiKho(item) === 'Sắp hết').length,
    })).sort((a, b) => a.sanPham.tenSanPham.localeCompare(b.sanPham.tenSanPham, 'vi'))
  }, [danhSachTheoPhamVi])

  function khopTuKhoa(item: TonKho) {
    const tim = tuKhoa.trim().toLowerCase()
    return [item.tenSanPham, item.maSanPham, item.maVach ?? '']
      .some(value => value.toLowerCase().includes(tim))
  }

  const ketQua = danhSachTheoPhamVi.filter(item =>
    khopTuKhoa(item) && (!chiXemCanhBao || trangThaiKho(item) !== 'Còn hàng')
  )
  // Lọc cả nhóm, không cộng lại chỉ các chi nhánh đang cảnh báo.
  const ketQuaTongHop = nhomSanPham.filter(nhom =>
    khopTuKhoa(nhom.sanPham) &&
    (!chiXemCanhBao || nhom.soHet + nhom.soSapHet > 0)
  )
  const soMatHang = xemTongHop ? nhomSanPham.length : danhSachTheoPhamVi.length
  const tongSoLuong = danhSachTheoPhamVi.reduce((tong, item) => tong + item.soLuongHienCo, 0)
  const soHetHang = danhSachTheoPhamVi.filter(item => trangThaiKho(item) === 'Hết hàng').length
  const soSapHet = danhSachTheoPhamVi.filter(item => trangThaiKho(item) === 'Sắp hết').length
  const soKetQua = xemTongHop ? ketQuaTongHop.length : ketQua.length

  const lichSuLoc = bienDong.filter((item) => {
    return (
      idChiNhanh === 'ALL' ||
      danhSach.some(
        (k) =>
          k.id === item.idTonKho &&
          k.idChiNhanh === Number(idChiNhanh),
      )
    )
  })

  return (
    <section className="container-fluid p-3 p-lg-4 text-start">
      <div className="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-4">
        <div>
          <h1 className="h3 fw-bold mb-1">
            Quản lý tồn kho
          </h1>
          <p className="text-secondary mb-0">
            Theo dõi tồn kho toàn chuỗi hoặc từng chi nhánh.
          </p>
        </div>

        <div className="d-flex flex-wrap gap-2">
          <button
            type="button"
            className="btn btn-outline-secondary"
            onClick={() => void lamMoi()}
            disabled={dangTai}
          >
            <RefreshCw size={16} className="me-2" />
            Làm mới
          </button>

          {taiKhoan.maVaiTro === 'MANAGER' && (
            <button
              type="button"
              className="btn btn-primary d-inline-flex align-items-center gap-2"
              onClick={() => setMoNhapKho(true)}
              disabled={taiKhoan.idChiNhanh === null}
              aria-haspopup="dialog"
              aria-expanded={moNhapKho}
            >
              <Plus size={17} aria-hidden="true" /> Nhập kho
            </button>
          )}
        </div>
      </div>

      {loi && (
        <div className="alert alert-danger py-2" role="alert">
          {loi}
        </div>
      )}

      <div className="row g-3 mb-4">
        <div className="col-12 col-md-4">
          <div className="card border-0 shadow-sm h-100">
            <div className="card-body d-flex align-items-center gap-3">
              <div className="rounded-3 bg-primary bg-opacity-10 p-3 text-primary">
                <Package size={25} />
              </div>
              <div>
                <div className="small text-secondary">
                  {xemTongHop ? 'Số mặt hàng toàn chuỗi' : 'Số mặt hàng'}
                </div>
                <div className="h4 fw-bold mb-0">
                  {soMatHang}
                </div>
              </div>
            </div>
          </div>
        </div>

        <div className="col-12 col-md-4">
          <div className="card border-0 shadow-sm h-100">
            <div className="card-body d-flex align-items-center gap-3">
              <div className="rounded-3 bg-success bg-opacity-10 p-3 text-success">
                <Warehouse size={25} />
              </div>
              <div>
                <div className="small text-secondary">
                  Tổng số lượng tồn
                </div>
                <div className="h4 fw-bold mb-0">
                  {tongSoLuong.toLocaleString('vi-VN')}
                </div>
              </div>
            </div>
          </div>
        </div>

        <div className="col-12 col-md-4">
          <div className="card border-0 shadow-sm h-100">
            <div className="card-body d-flex align-items-center gap-3">
              <div className="rounded-3 bg-warning bg-opacity-10 p-3 text-warning">
                <AlertTriangle size={25} />
              </div>
              <div>
                <div className="small text-secondary">
                  {xemTongHop ? 'Cảnh báo theo chi nhánh' : 'Cần chú ý'}
                </div>
                <div className="h4 fw-bold mb-0">
                  {soSapHet + soHetHang}
                </div>
                <div className="small text-secondary">
                  {soSapHet} sắp hết · {soHetHang} hết hàng
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div className="card border-0 shadow-sm rounded-3 mb-4">
        <div className="card-body">
          <div className="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-3">
            <h2 className="h5 fw-semibold mb-0">
              {xemTongHop ? 'Tổng hợp tồn kho toàn chuỗi' : 'Danh sách tồn kho'}
            </h2>
            <span className="badge text-bg-primary">
              {soKetQua} kết quả
            </span>
          </div>

          <div className="row g-2 mb-3">
            <div className="col-12 col-lg-5">
              <div className="input-group">
                <span className="input-group-text bg-white">
                  <Search size={17} />
                </span>
                <input
                  className="form-control"
                  placeholder="Tìm tên, mã sản phẩm hoặc mã vạch..."
                  value={tuKhoa}
                  onChange={(e) => setTuKhoa(e.target.value)}
                />
              </div>
            </div>

            <div className="col-12 col-md-6 col-lg-4">
              <select
                className="form-select"
                value={idChiNhanh}
                onChange={(e) => setIdChiNhanh(e.target.value)}
              >
                <option value="ALL">{taiKhoan.maVaiTro === 'ADMIN' ? 'Tất cả chi nhánh (tổng hợp)' : 'Chi nhánh phụ trách'}</option>
                {chiNhanh.map((cn) => (
                  <option key={cn.id} value={cn.id}>
                    {cn.tenChiNhanh}
                  </option>
                ))}
              </select>
            </div>

            <div className="col-12 col-md-6 col-lg-3">
              <button
                type="button"
                className={`btn w-100 ${
                  chiXemCanhBao
                    ? 'btn-warning'
                    : 'btn-outline-warning'
                }`}
                onClick={() =>
                  setChiXemCanhBao((value) => !value)
                }
              >
                <AlertTriangle size={16} className="me-2" />
                {chiXemCanhBao
                  ? 'Đang lọc cảnh báo'
                  : 'Chỉ xem cảnh báo'}
              </button>
            </div>
          </div>

          {dangTai ? (
            <div className="text-center text-secondary py-5">
              Đang tải dữ liệu tồn kho...
            </div>
          ) : soKetQua === 0 ? (
            <div className="text-center text-secondary py-5">
              Không có dữ liệu tồn kho phù hợp.
            </div>
          ) : xemTongHop ? (
            <div className="table-responsive">
              <table className="table table-hover align-middle mb-0">
                <thead className="table-light">
                  <tr>
                    <th>Sản phẩm</th>
                    <th>Giá bán</th>
                    <th className="text-center">Tổng tồn toàn chuỗi</th>
                    <th>Chi tiết theo chi nhánh</th>
                    <th>Trạng thái</th>
                  </tr>
                </thead>
                <tbody>
                  {ketQuaTongHop.map(({ sanPham: sp, chiTiet, tongTon, soHet, soSapHet }) => (
                    <tr key={sp.idSanPham}>
                      <td>
                        <div className="fw-semibold">{sp.tenSanPham}</div>
                        <div className="small text-secondary">{sp.maSanPham}{sp.maVach ? ` · ${sp.maVach}` : ''}</div>
                      </td>
                      <td className="text-nowrap">{hienTien(sp.giaBan)}</td>
                      <td className="text-center">
                        <strong className={tongTon <= 0 ? 'text-danger' : 'text-body'}>{tongTon.toLocaleString('vi-VN')}</strong>
                        <span className="small text-secondary ms-1">{sp.donViTinh}</span>
                      </td>
                      <td>
                        {chiTiet.map(item => (
                          <div key={item.idChiNhanh} className="d-flex flex-wrap gap-2 justify-content-between small py-1">
                            <span>{item.tenChiNhanh}</span>
                            <span className={trangThaiKho(item) === 'Hết hàng' ? 'text-danger' : trangThaiKho(item) === 'Sắp hết' ? 'text-warning' : 'text-body'}>
                              <strong>{item.soLuongHienCo.toLocaleString('vi-VN')}</strong>
                              {item.nguongCanhBao !== null && <span className="text-secondary"> · ngưỡng {item.nguongCanhBao}</span>}
                            </span>
                          </div>
                        ))}
                      </td>
                      <td>
                        <span className={`badge ${tongTon <= 0 ? 'text-bg-danger' : soHet + soSapHet > 0 ? 'text-bg-warning' : 'text-bg-success'}`}>
                          {tongTon <= 0 ? 'Hết hàng toàn chuỗi' : soHet + soSapHet > 0 ? 'Có chi nhánh thiếu hàng' : 'Còn hàng'}
                        </span>
                        {soHet + soSapHet > 0 && <div className="small text-secondary mt-1">{soHet} hết · {soSapHet} sắp hết</div>}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <div className="table-responsive">
              <table className="table table-hover align-middle mb-0">
                <thead className="table-light">
                  <tr>
                    <th>Sản phẩm</th>
                    <th>Chi nhánh</th>
                    <th>Giá bán</th>
                    <th className="text-center">Tồn hiện có</th>
                    <th className="text-center">Ngưỡng cảnh báo</th>
                    <th>Trạng thái</th>
                    <th>Cập nhật</th>
                  </tr>
                </thead>

                <tbody>
                  {ketQua.map((item) => {
                    const trangThai = trangThaiKho(item)

                    return (
                      <tr key={`${item.idChiNhanh}-${item.idSanPham}`}>
                        <td>
                          <div className="fw-semibold">
                            {item.tenSanPham}
                          </div>
                          <div className="small text-secondary">
                            {item.maSanPham}
                            {item.maVach
                              ? ` · ${item.maVach}`
                              : ''}
                          </div>
                        </td>

                        <td>{item.tenChiNhanh}</td>

                        <td className="text-nowrap">
                          {hienTien(item.giaBan)}
                        </td>

                        <td className="text-center">
                          <span className={`fw-bold ${
                            item.soLuongHienCo <= 0
                              ? 'text-danger'
                              : 'text-body'
                          }`}>
                            {item.soLuongHienCo}
                          </span>
                          <span className="small text-secondary ms-1">
                            {item.donViTinh}
                          </span>
                        </td>

                        <td className="text-center">
                          {item.nguongCanhBao ?? '—'}
                        </td>

                        <td>
                          <span className={`badge ${
                            trangThai === 'Hết hàng'
                              ? 'text-bg-danger'
                              : trangThai === 'Sắp hết'
                                ? 'text-bg-warning'
                                : 'text-bg-success'
                          }`}>
                            {trangThai}
                          </span>
                        </td>

                        <td className="small text-secondary text-nowrap">
                          {item.thoiGianCapNhat
                            ? hienThoiGian(item.thoiGianCapNhat)
                            : 'Chưa nhập kho'}
                        </td>
                      </tr>
                    )
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>

      <div className="card border-0 shadow-sm rounded-3">
        <div className="card-body">
          <div className="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <div>
              <h2 className="h5 fw-semibold mb-1">
                Lịch sử biến động kho
              </h2>
              <p className="small text-secondary mb-0">
                100 giao dịch gần nhất.
              </p>
            </div>
          </div>

          {dangTai ? (
            <p className="text-secondary mb-0">
              Đang tải lịch sử...
            </p>
          ) : lichSuLoc.length === 0 ? (
            <div className="text-center text-secondary py-4">
              Chưa có lịch sử biến động kho.
            </div>
          ) : (
            <div className="table-responsive">
              <table className="table table-hover align-middle mb-0">
                <thead className="table-light">
                  <tr>
                    <th>Thời gian</th>
                    <th>Sản phẩm</th>
                    <th>Chi nhánh</th>
                    <th>Loại biến động</th>
                    <th className="text-center">Số lượng</th>
                    <th>Chứng từ</th>
                    <th>Người thực hiện</th>
                  </tr>
                </thead>

                <tbody>
                  {lichSuLoc.map((item) => (
                    <tr key={item.id}>
                      <td className="small text-nowrap">
                        {hienThoiGian(item.thoiGianTao)}
                      </td>

                      <td>
                        <div className="fw-semibold">
                          {item.tenSanPham}
                        </div>
                        <div className="small text-secondary">
                          {item.maSanPham}
                        </div>
                      </td>

                      <td>{item.tenChiNhanh}</td>

                      <td>{tenBienDong(item.loaiBienDong)}</td>

                      <td className="text-center fw-semibold">
                        <span className={
                          item.soLuongThayDoi < 0
                            ? 'text-danger'
                            : 'text-success'
                        }>
                          {item.soLuongThayDoi > 0 ? '+' : ''}
                          {item.soLuongThayDoi}
                        </span>
                      </td>

                      <td className="small">
                        {item.maChungTu || '—'}
                        {item.lyDo && (
                          <div className="text-secondary">
                            {item.lyDo}
                          </div>
                        )}
                      </td>

                      <td className="small">
                        {item.tenNguoiThucHien || 'Hệ thống'}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>
      {taiKhoan.maVaiTro === 'MANAGER' && moNhapKho && (
        <CuaSoNhapKho
          tenChiNhanh={taiKhoan.tenChiNhanh ?? ''}
          onDong={() => setMoNhapKho(false)}
          onDaNhap={() => void lamMoi()}
        />
      )}
    </section>
  )
}

// Cua so nhap kho: chi duoc mount khi bam nut Nhap kho.
function CuaSoNhapKho({ tenChiNhanh, onDong, onDaNhap }: {
  tenChiNhanh: string
  onDong: () => void
  onDaNhap: () => void
}) {
  const dialog = useRef<HTMLDialogElement>(null)
  const [dangLuu, setDangLuu] = useState(false)

  useEffect(() => {
    const node = dialog.current
    node?.showModal()
    return () => node?.close()
  }, [])

  return (
    <dialog
      ref={dialog}
      className="pos-nhap-kho border rounded-3 shadow p-0"
      aria-labelledby="tieu-de-nhap-kho"
      onCancel={(event) => {
        event.preventDefault()
        if (!dangLuu) onDong()
      }}
      style={{
        position: 'fixed',
        inset: '72px 16px auto auto',
        margin: 0,
        width: 'min(420px, calc(100vw - 32px))',
        maxHeight: 'calc(100dvh - 88px)',
        overflowY: 'auto',
      }}
    >
      <style>{`
        .pos-nhap-kho::backdrop { background: rgba(15, 23, 42, .18); }
        .pos-nhap-kho[open] { animation: pos-nhap-kho-mo .18s ease-out; }
        @keyframes pos-nhap-kho-mo {
          from { opacity: 0; transform: translateX(32px); }
          to { opacity: 1; transform: translateX(0); }
        }
        @media (prefers-reduced-motion: reduce) {
          .pos-nhap-kho[open] { animation: none; }
        }
      `}</style>
      <header className="d-flex align-items-center justify-content-between gap-2 px-3 py-2 border-bottom">
        <h2 id="tieu-de-nhap-kho" className="h5 mb-0">Nhập hàng vào kho</h2>
        <button
          type="button"
          className="btn btn-sm btn-light"
          aria-label="Đóng cửa sổ nhập kho"
          disabled={dangLuu}
          onClick={onDong}
        >
          <X size={20} aria-hidden="true" />
        </button>
      </header>
      <div className="p-3">
        <NhapKhoForm
          tenChiNhanh={tenChiNhanh}
          onDaNhap={onDaNhap}
          onDangLuuChange={setDangLuu}
        />
      </div>
    </dialog>
  )
}
