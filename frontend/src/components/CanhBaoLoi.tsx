import { useEffect, useLayoutEffect, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { AlertCircle, CheckCircle2, X } from 'lucide-react'

type Props = {
  noiDung: string
  onDong: () => void
  loai?: 'loi' | 'thanh-cong'
}


export default function CanhBaoLoi({ noiDung, onDong, loai = 'loi' }: Props) {
  const moc = useRef<HTMLSpanElement>(null)
  const dong = useRef(onDong)
  const [host, setHost] = useState<HTMLElement | null>(null)
  const [hover, setHover] = useState(false)
  const [focus, setFocus] = useState(false)
  const thanhCong = loai === 'thanh-cong'

  useLayoutEffect(() => {
    setHost(moc.current?.closest('dialog') ?? document.body)
  }, [])
  useEffect(() => { dong.current = onDong }, [onDong])
  useEffect(() => {
    if (!host || hover || focus) return
    const timer = window.setTimeout(() => dong.current(), thanhCong ? 4500 : 9000)
    return () => window.clearTimeout(timer)
  }, [host, hover, focus, noiDung, thanhCong])

  const Icon = thanhCong ? CheckCircle2 : AlertCircle
  const color = thanhCong ? '#15803d' : '#dc2626'
  return <>
    <span ref={moc} hidden aria-hidden="true" />
    {host && createPortal(
      <div className="pos-toast-react" style={{
        position: 'fixed', top: 'max(76px, env(safe-area-inset-top))', left: '50%',
        transform: 'translateX(-50%)', zIndex: 10000,
        width: 'min(460px, calc(100vw - 32px))', pointerEvents: 'auto',
        background: '#fff', color: '#20262e', border: '1px solid #e5e7eb',
        borderLeft: `4px solid ${color}`, borderRadius: 12,
        boxShadow: '0 12px 35px rgba(15, 23, 42, .18)',
      }}
        onMouseEnter={() => setHover(true)} onMouseLeave={() => setHover(false)}
        onFocusCapture={() => setFocus(true)}
        onBlurCapture={e => { if (!e.currentTarget.contains(e.relatedTarget)) setFocus(false) }}>
        <style>{`
          .pos-toast-react { animation: pos-toast-enter .2s ease-out both; }
          @keyframes pos-toast-enter { from { opacity: 0; transform: translate(-50%, -8px); } to { opacity: 1; transform: translate(-50%, 0); } }
          @media (prefers-reduced-motion: reduce) { .pos-toast-react { animation: none; } }
        `}</style>
        <div className="d-flex align-items-start gap-3 p-3 text-start">
          <div className="rounded-circle d-inline-flex align-items-center justify-content-center flex-shrink-0"
            style={{ width: 36, height: 36, color, background: thanhCong ? '#ecfdf3' : '#fef2f2' }}>
            <Icon size={22} aria-hidden="true" />
          </div>
          <div className="flex-grow-1" style={{ minWidth: 0 }} role={thanhCong ? 'status' : 'alert'} aria-atomic="true">
            <div className="fw-semibold mb-1">{thanhCong ? 'Thành công' : 'Không thể thực hiện'}</div>
            <div className="small text-break" style={{ whiteSpace: 'pre-wrap', maxHeight: '40dvh', overflowY: 'auto' }}>{noiDung}</div>
          </div>
          <button type="button" className="btn btn-sm btn-light flex-shrink-0 p-1" aria-label="Đóng thông báo" onClick={onDong}><X size={17}/></button>
        </div>
      </div>, host
    )}
  </>
}
