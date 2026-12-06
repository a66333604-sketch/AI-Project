from io import BytesIO
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import PageBreak, Paragraph, SimpleDocTemplate, Table, TableStyle

from ..schemas.prediction import ModelMetadata, TestMetrics
from .insights import comparison_entries


TITLE = "CardioLens Audit Report"
MARGIN = 42
INK = colors.HexColor("#19334C")
SUBTLE = colors.HexColor("#52687B")
RULE = colors.HexColor("#D7E1EA")
PAGE_TITLE = ParagraphStyle(
    "AuditTitle", fontName="Helvetica-Bold", fontSize=24, leading=28,
    textColor=INK, spaceAfter=8,
)
SECTION = ParagraphStyle(
    "AuditSection", fontName="Helvetica-Bold", fontSize=12, leading=15,
    textColor=INK, spaceBefore=12, spaceAfter=5, keepWithNext=True,
)
BODY = ParagraphStyle(
    "AuditBody", fontName="Helvetica", fontSize=9, leading=12,
    textColor=INK, spaceAfter=6,
)
CELL = ParagraphStyle("AuditCell", parent=BODY, fontSize=8.5, leading=11)
HEADER_CELL = ParagraphStyle(
    "AuditTableHeader", parent=CELL, fontName="Helvetica-Bold", textColor=colors.white,
)


def _table(rows: list, widths: tuple[int, ...]) -> Table:
    header, *data = rows
    cells = [[Paragraph(escape(str(value)), HEADER_CELL) for value in header]]
    cells.extend([Paragraph(escape(str(value)), CELL) for value in row] for row in data)
    table = Table(cells, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.spaceAfter = 4
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), INK),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.HexColor("#F0F5F9"), colors.white]),
        ("LINEBELOW", (0, -1), (-1, -1), 0.5, RULE),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))
    return table


def _percent(value: float | None) -> str:
    return "Unavailable" if value is None else f"{value:.2%}"


def _recall_gap(value: float | None) -> str:
    return "Unavailable" if value is None else f"{100 * value:.2f} percentage points"


def _test_results(metrics: TestMetrics) -> tuple:
    return (
        _percent(metrics.accuracy),
        _percent(metrics.precision),
        _percent(metrics.recall),
        _percent(metrics.f1),
        _percent(metrics.roc_auc),
        metrics.false_negatives,
        metrics.false_positives,
    )


def _evaluation_page(metadata: ModelMetadata, generated_at: str) -> list:
    test_columns = ("Accuracy", "Precision", "Recall", "F1", "Test AUC", "FN", "FP")
    comparison_rows = [("Model", "Train CV AUC", *test_columns)]
    for entry in comparison_entries(metadata):
        name = f"{entry.model} (selected)" if entry.selected else entry.model
        comparison_rows.append((name, _percent(entry.cv_roc_auc), *_test_results(entry.test_metrics)))

    shap = metadata.global_shap
    return [
        Paragraph(TITLE, PAGE_TITLE),
        Paragraph("Aggregate model evaluation for the educational demo.", BODY),
        _table([
            ("Evaluation record", "Value"),
            ("Selected model", metadata.model_name),
            ("Model SHA-256", metadata.model_sha256),
            ("Metadata schema", metadata.schema_version),
            ("Evaluated at (UTC)", metadata.generated_at),
            ("Report generated (UTC)", generated_at),
        ], (130, 371)),
        Paragraph("Held-out test performance", SECTION),
        Paragraph(
            f"{escape(metadata.dataset_name)} | {metadata.training_samples} training records | "
            f"{metadata.testing_samples} held-out records | Split seed {metadata.split_seed}. "
            "FN and FP are false negatives and false positives.",
            BODY,
        ),
        _table([
            ("Model", *test_columns),
            (metadata.model_name, *_test_results(metadata.test_metrics)),
            (metadata.baseline.model, *_test_results(metadata.baseline.test_metrics)),
        ], (126, 61, 61, 61, 61, 61, 35, 35)),
        Paragraph("Model comparison", SECTION),
        Paragraph(
            "Selection used training cross-validation ROC-AUC. Entries are ordered by held-out "
            "test recall, with model names breaking ties.",
            BODY,
        ),
        _table(comparison_rows, (106, 58, 56, 56, 56, 44, 55, 35, 35)),
        Paragraph("Global SHAP - five leading features", SECTION),
        Paragraph(
            f"{escape(shap.method)} using {shap.evaluation_samples} evaluation records. "
            "Values show mean absolute contributions in log-odds.",
            BODY,
        ),
        _table([
            ("Feature", "Mean absolute SHAP (log-odds)"),
            *((item.feature, f"{item.mean_abs_shap:.4f}") for item in shap.top_5),
        ], (205, 296)),
    ]


def _review_page(metadata: ModelMetadata) -> list:
    stability = metadata.explanation_stability
    bias = metadata.bias_check
    checklist = metadata.review_checklist
    subgroup_rows = [
        ("Dimension / group", "Samples", "Positive cases", "True positives",
         "Recall", "Recall 95% CI", "Small positive support"),
    ]
    subgroup_notes = []
    for dimension, evaluation in (("Sex", bias.sex), ("Age", bias.age)):
        gap = _recall_gap(evaluation.recall_gap)
        warning = "Small positive support flagged." if evaluation.small_support_warning else ""
        status = escape(evaluation.status.replace("_", " "))
        subgroup_notes.append(Paragraph(
            f"{dimension} recall gap: {gap}. Source status: {status}. {warning}",
            BODY,
        ))
        for group in evaluation.groups:
            interval = "Unavailable"
            if group.recall_ci95 is not None:
                lower, upper = group.recall_ci95
                interval = f"{_percent(lower)} to {_percent(upper)}"
            subgroup_rows.append((
                f"{dimension} / {group.group}",
                group.sample_count,
                group.positive_count,
                group.true_positives,
                _percent(group.recall),
                interval,
                "Yes" if group.small_positive_support else "No",
            ))

    return [
        Paragraph("Stability, bias and review", PAGE_TITLE),
        Paragraph("Explanation stability", SECTION),
        Paragraph(
            f"{escape(stability.method)}. Top {stability.top_k} features. "
            f"Perturbation size {_percent(stability.perturbation_fraction_of_training_iqr)} "
            f"of training IQR across {escape(', '.join(stability.perturbed_features))}.",
            BODY,
        ),
        _table([
            ("Test samples", "Samples with valid trials", "Trials", "Unchanged trials", "Stability rate"),
            (stability.test_samples, stability.samples_with_valid_trials, stability.trials,
             stability.unchanged_trials, _percent(stability.stability_rate)),
        ], (94, 116, 83, 110, 98)),
        Paragraph(
            f"Source status: {escape(stability.status.replace('_', ' '))}. "
            f"Acceptance: {escape(stability.acceptance_status.replace('_', ' '))}.",
            BODY,
        ),
        Paragraph("Subgroup bias check", SECTION),
        Paragraph(
            f"Metric: {escape(bias.metric.replace('_', ' '))}. Age cutoff {bias.age_cutoff} years. "
            f"Small-support threshold {bias.small_positive_support_threshold} positive cases. "
            f"Largest exported recall gap: {_recall_gap(bias.max_recall_gap)}. "
            f"Acceptance: {escape(bias.acceptance_status.replace('_', ' '))}.",
            BODY,
        ),
        _table(subgroup_rows, (96, 51, 58, 58, 65, 94, 79)),
        *subgroup_notes,
        Paragraph(escape(bias.limitation), BODY),
        Paragraph("Review checklist", SECTION),
        _table([
            ("Check", "Source status", "Acceptance"),
            (f"Performance vs baseline ({checklist.performance_vs_baseline.metric.replace('_', ' ')})",
             checklist.performance_vs_baseline.status.replace("_", " "),
             checklist.performance_vs_baseline.acceptance_status.replace("_", " ")),
            ("Explanation stability", checklist.explanation_stability.status.replace("_", " "),
             checklist.explanation_stability.acceptance_status.replace("_", " ")),
            ("Bias by age and sex", checklist.bias_by_age_and_sex.status.replace("_", " "),
             checklist.bias_by_age_and_sex.acceptance_status.replace("_", " ")),
        ], (230, 132, 139)),
        Paragraph("Limitations", SECTION),
        *(Paragraph(escape(limitation), BODY, bulletText="-") for limitation in metadata.limitations),
    ]


def _footer(canvas, document) -> None:
    canvas.saveState()
    canvas.setStrokeColor(RULE)
    canvas.line(MARGIN, 35, A4[0] - MARGIN, 35)
    canvas.setFillColor(SUBTLE)
    canvas.setFont("Helvetica", 8)
    canvas.drawString(MARGIN, 23, "CardioLens | Model evaluation")
    canvas.drawRightString(A4[0] - MARGIN, 23, f"Page {document.page}")
    canvas.restoreState()


def build_audit_report(metadata: ModelMetadata, generated_at: str) -> bytes:
    with BytesIO() as buffer:
        document = SimpleDocTemplate(
            buffer, pagesize=A4, title=TITLE, author="CardioLens",
            leftMargin=MARGIN, rightMargin=MARGIN, topMargin=38, bottomMargin=MARGIN,
        )
        story = [*_evaluation_page(metadata, generated_at), PageBreak(), *_review_page(metadata)]
        document.build(story, onFirstPage=_footer, onLaterPages=_footer)
        return buffer.getvalue()
