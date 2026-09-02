import { jsPDF } from 'jspdf'
import { formatCFA } from './format'

export interface ReceiptRow {
  label: string
  value: string
}

export interface ReceiptOptions {
  /** Shown in the header pill, e.g. "Reçu de transfert". */
  documentTitle: string
  reference: string
  /** Label above the big amount figure, e.g. "Montant envoyé". */
  amountLabel: string
  amount: number
  status?: string
  rows: ReceiptRow[]
  accountHolder: string
  accountNumber: string
  date?: Date
}

// Brand palette (mirrors tailwind.config.js) as 0–255 RGB triples for jsPDF.
const BRAND_700: [number, number, number] = [37, 50, 163]
const BRAND_600: [number, number, number] = [44, 62, 199]
const SLATE_900: [number, number, number] = [15, 23, 42]
const SLATE_500: [number, number, number] = [100, 116, 139]
const SLATE_400: [number, number, number] = [148, 163, 184]
const SLATE_200: [number, number, number] = [226, 232, 240]
const SLATE_50: [number, number, number] = [248, 250, 252]
const EMERALD_600: [number, number, number] = [5, 150, 105]
const EMERALD_50: [number, number, number] = [236, 253, 245]

const PAGE_W = 148
const PAGE_H = 210
const MARGIN = 14
const CONTENT_W = PAGE_W - MARGIN * 2

// jsPDF's standard fonts use WinAnsi encoding, which has no glyph for the
// narrow no-break space (U+202F) or other Unicode space variants that
// Intl's fr-FR number/date formatting inserts (e.g. as a thousands
// separator) — left unhandled they render as a stray "/". Every string
// drawn on the page is normalized through this first. Built from char
// codes (rather than literal characters in a regex) so the source file
// stays plain ASCII and no invisible characters slip into the codebase.
const NON_STANDARD_SPACE_CODES = [0x00a0, 0x2002, 0x2003, 0x2009, 0x202f, 0x205f, 0x3000]

function pdfSafe(text: string): string {
  let result = text
  for (const code of NON_STANDARD_SPACE_CODES) {
    result = result.split(String.fromCharCode(code)).join(' ')
  }
  return result
}

function amountForPdf(value: number): string {
  return pdfSafe(formatCFA(value))
}

/**
 * Renders a clean, single-page A5 transaction receipt and triggers a
 * download. Used everywhere the dashboard confirms a money movement
 * (transfers, recharges, withdrawals, bill payments, credit purchases) so
 * every receipt in the app shares the same professional layout.
 */
export function downloadReceiptPdf(opts: ReceiptOptions): void {
  const doc = new jsPDF({ unit: 'mm', format: [PAGE_W, PAGE_H] })
  const date = opts.date ?? new Date()
  const status = pdfSafe(opts.status ?? 'Validé')
  const documentTitle = pdfSafe(opts.documentTitle)
  const reference = pdfSafe(opts.reference)
  const amountLabel = pdfSafe(opts.amountLabel)
  const accountHolder = pdfSafe(opts.accountHolder)
  const accountNumber = pdfSafe(opts.accountNumber)
  const rows = opts.rows.map((r) => ({ label: pdfSafe(r.label), value: pdfSafe(r.value) }))

  // --- Header band ---
  doc.setFillColor(...BRAND_700)
  doc.rect(0, 0, PAGE_W, 34, 'F')

  doc.setTextColor(255, 255, 255)
  doc.setFont('helvetica', 'bold')
  doc.setFontSize(15)
  doc.text('easyExchange', MARGIN, 15)

  doc.setFont('helvetica', 'normal')
  doc.setFontSize(7.5)
  doc.setTextColor(198, 206, 245)
  doc.text('F I N T E C H', MARGIN, 20.5)

  doc.setFont('helvetica', 'bold')
  doc.setFontSize(9)
  doc.setTextColor(255, 255, 255)
  doc.text(documentTitle.toUpperCase(), PAGE_W - MARGIN, 15, { align: 'right', maxWidth: 70 })
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(8)
  doc.setTextColor(198, 206, 245)
  doc.text(reference, PAGE_W - MARGIN, 20.5, { align: 'right' })

  let y = 46

  // --- Status + date row ---
  doc.setFillColor(...EMERALD_50)
  const badgeWidth = doc.getTextWidth(status) + 12
  doc.roundedRect(MARGIN, y - 5, badgeWidth, 7, 3.5, 3.5, 'F')
  doc.setFillColor(...EMERALD_600)
  doc.circle(MARGIN + 5, y - 1.5, 1.1, 'F')
  doc.setTextColor(...EMERALD_600)
  doc.setFont('helvetica', 'bold')
  doc.setFontSize(8.5)
  doc.text(status, MARGIN + 9, y - 1)

  doc.setTextColor(...SLATE_500)
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(8.5)
  doc.text(pdfSafe(formatReceiptDate(date)), PAGE_W - MARGIN, y - 1, { align: 'right' })

  y += 14

  // --- Big amount ---
  doc.setTextColor(...SLATE_500)
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(9)
  doc.text(amountLabel.toUpperCase(), MARGIN, y)
  y += 9
  doc.setTextColor(...SLATE_900)
  doc.setFont('helvetica', 'bold')
  doc.setFontSize(24)
  doc.text(amountForPdf(opts.amount), MARGIN, y)

  y += 10
  doc.setDrawColor(...SLATE_200)
  doc.setLineWidth(0.3)
  doc.line(MARGIN, y, PAGE_W - MARGIN, y)
  y += 10

  // --- Detail rows ---
  doc.setFont('helvetica', 'normal')
  for (const row of rows) {
    doc.setFontSize(9)
    doc.setTextColor(...SLATE_500)
    doc.text(row.label, MARGIN, y)
    doc.setFont('helvetica', 'bold')
    doc.setTextColor(...SLATE_900)
    doc.text(row.value, PAGE_W - MARGIN, y, { align: 'right', maxWidth: CONTENT_W * 0.6 })
    doc.setFont('helvetica', 'normal')
    y += 8
  }

  y += 2
  doc.setDrawColor(...SLATE_200)
  doc.line(MARGIN, y, PAGE_W - MARGIN, y)
  y += 10

  // --- Account holder block ---
  doc.setFillColor(...SLATE_50)
  doc.roundedRect(MARGIN, y - 6, CONTENT_W, 20, 2.5, 2.5, 'F')
  doc.setFontSize(8)
  doc.setTextColor(...SLATE_400)
  doc.text('COMPTE DÉBITÉ', MARGIN + 6, y)
  doc.setFontSize(10)
  doc.setFont('helvetica', 'bold')
  doc.setTextColor(...SLATE_900)
  doc.text(accountHolder, MARGIN + 6, y + 6.5)
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(9)
  doc.setTextColor(...SLATE_500)
  doc.text(accountNumber, MARGIN + 6, y + 11.5)

  // --- Footer ---
  const footerY = PAGE_H - 24
  doc.setDrawColor(...SLATE_200)
  doc.line(MARGIN, footerY, PAGE_W - MARGIN, footerY)
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(7.5)
  doc.setTextColor(...SLATE_400)
  doc.text(
    'Ce reçu a été généré électroniquement par easyExchange et fait foi de la transaction.',
    MARGIN,
    footerY + 6,
    { maxWidth: CONTENT_W },
  )
  doc.text('easyExchange SA · Lomé, Togo · support@easyexchange.tg', MARGIN, footerY + 11)
  doc.setTextColor(...BRAND_600)
  doc.text(`Réf. ${reference}`, PAGE_W - MARGIN, footerY + 11, { align: 'right' })

  doc.save(`recu-${reference}.pdf`)
}

function formatReceiptDate(date: Date): string {
  const formatted = new Intl.DateTimeFormat('fr-FR', {
    day: '2-digit',
    month: 'long',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(date)
  return formatted.replace(' à ', ' · ').replace(',', ' ·')
}
