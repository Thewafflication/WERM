"""Generate tagged WERM Word examples at selected DYMO label dimensions."""

from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parents[1]
EXAMPLES = ROOT / "docs" / "examples"
SOURCE = EXAMPLES / "werm-59x190-test-label.docx"
W_NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
XML_NS = "http://www.w3.org/XML/1998/namespace"
ET.register_namespace("w", W_NS)

TAGS = {
    "description": ("WERM.Product.Description", "Product description"),
    "plu": ("WERM.Product.PLU", "PLU"),
    "ingredients": ("WERM.Product.IngredientsStatement", "Ingredients statement"),
    "safe": ("WERM.Product.SafeHandlingRequired", "YES or NO"),
    "customer_code": ("WERM.Customer.Code", "Customer code"),
    "customer_name": ("WERM.Customer.Name", "Customer name"),
    "amount": ("WERM.Price.Amount", "$12.99"),
    "price_type": ("WERM.Price.Type", "MARKED"),
    "basis": ("WERM.Price.Basis", "per lb"),
}


def add_run(paragraph, text, size, bold=False):
    run = ET.SubElement(paragraph, f"{{{W_NS}}}r")
    properties = ET.SubElement(run, f"{{{W_NS}}}rPr")
    ET.SubElement(properties, f"{{{W_NS}}}rFonts", {
        f"{{{W_NS}}}ascii": "Arial",
        f"{{{W_NS}}}hAnsi": "Arial",
        f"{{{W_NS}}}cs": "Arial",
    })
    if bold:
        ET.SubElement(properties, f"{{{W_NS}}}b")
    ET.SubElement(properties, f"{{{W_NS}}}sz", {f"{{{W_NS}}}val": str(size * 2)})
    text_node = ET.SubElement(run, f"{{{W_NS}}}t")
    if text[:1].isspace() or text[-1:].isspace():
        text_node.set(f"{{{XML_NS}}}space", "preserve")
    text_node.text = text


def add_control(paragraph, tag_key, size, bold=False):
    tag, placeholder = TAGS[tag_key]
    control = ET.SubElement(paragraph, f"{{{W_NS}}}sdt")
    properties = ET.SubElement(control, f"{{{W_NS}}}sdtPr")
    control_run_properties = ET.SubElement(properties, f"{{{W_NS}}}rPr")
    ET.SubElement(control_run_properties, f"{{{W_NS}}}rFonts", {
        f"{{{W_NS}}}ascii": "Arial",
        f"{{{W_NS}}}hAnsi": "Arial",
        f"{{{W_NS}}}cs": "Arial",
    })
    if bold:
        ET.SubElement(control_run_properties, f"{{{W_NS}}}b")
    ET.SubElement(control_run_properties, f"{{{W_NS}}}sz", {
        f"{{{W_NS}}}val": str(size * 2)
    })
    ET.SubElement(properties, f"{{{W_NS}}}alias", {
        f"{{{W_NS}}}val": tag.split(".")[-1]
    })
    ET.SubElement(properties, f"{{{W_NS}}}tag", {f"{{{W_NS}}}val": tag})
    ET.SubElement(properties, f"{{{W_NS}}}id", {f"{{{W_NS}}}val": str(900000000 + list(TAGS).index(tag_key))})
    ET.SubElement(properties, f"{{{W_NS}}}text")
    content = ET.SubElement(control, f"{{{W_NS}}}sdtContent")
    add_run(content, placeholder, size, bold)


def add_paragraph(body, parts, size, *, bold=False, before=0, after=45):
    paragraph = ET.SubElement(body, f"{{{W_NS}}}p")
    properties = ET.SubElement(paragraph, f"{{{W_NS}}}pPr")
    ET.SubElement(properties, f"{{{W_NS}}}spacing", {
        f"{{{W_NS}}}before": str(before),
        f"{{{W_NS}}}after": str(after),
        f"{{{W_NS}}}line": str(max(100, size * 24)),
        f"{{{W_NS}}}lineRule": "auto",
    })
    for kind, value in parts:
        if kind == "tag":
            add_control(paragraph, value, size, bold)
        else:
            add_run(paragraph, value, size, bold)
    return paragraph


def document_xml(width_twips, height_twips, lines, base_size, margin_twips):
    document = ET.Element(f"{{{W_NS}}}document")
    body = ET.SubElement(document, f"{{{W_NS}}}body")
    for parts, size, bold, after in lines:
        add_paragraph(body, parts, size or base_size, bold=bold, after=after)
    section = ET.SubElement(body, f"{{{W_NS}}}sectPr")
    ET.SubElement(section, f"{{{W_NS}}}pgSz", {
        f"{{{W_NS}}}w": str(width_twips),
        f"{{{W_NS}}}h": str(height_twips),
    })
    ET.SubElement(section, f"{{{W_NS}}}pgMar", {
        f"{{{W_NS}}}top": str(margin_twips),
        f"{{{W_NS}}}right": str(margin_twips),
        f"{{{W_NS}}}bottom": str(margin_twips),
        f"{{{W_NS}}}left": str(margin_twips),
        f"{{{W_NS}}}header": "0",
        f"{{{W_NS}}}footer": "0",
        f"{{{W_NS}}}gutter": "0",
    })
    return ET.tostring(document, encoding="utf-8", xml_declaration=True)


def make_lines(size_name):
    if size_name == "shipping":
        return [
            ([("text", "WERM - TEST LABEL")], 10, True, 90),
            ([("tag", "description")], 12, True, 100),
            ([("text", "PLU: "), ("tag", "plu")], 8, True, 50),
            ([("text", "PRICE  "), ("tag", "amount")], 16, True, 50),
            ([("tag", "price_type"), ("text", "  "), ("tag", "basis")], 8, True, 90),
            ([("tag", "customer_name")], 10, True, 30),
            ([("text", "Code: "), ("tag", "customer_code")], 8, False, 70),
            ([("text", "INGREDIENTS: "), ("tag", "ingredients")], 7, False, 100),
            ([("text", "SAFE HANDLING: "), ("tag", "safe")], 8, True, 100),
            ([("text", "TEST PRINT ONLY - NOT FOR SALE")], 7, True, 0),
        ]
    if size_name == "address":
        return [
            ([("text", "WERM - TEST LABEL")], 8, True, 70),
            ([("tag", "description")], 9, True, 60),
            ([("text", "PLU: "), ("tag", "plu")], 7, True, 45),
            ([("text", "PRICE: "), ("tag", "amount")], 9, True, 45),
            ([("text", "Type: "), ("tag", "price_type")], 7, False, 35),
            ([("text", "Basis: "), ("tag", "basis")], 7, False, 45),
            ([("text", "Customer: "), ("tag", "customer_name")], 7, False, 35),
            ([("text", "Code: "), ("tag", "customer_code")], 7, False, 45),
            ([("text", "Ingredients: "), ("tag", "ingredients")], 6, False, 45),
            ([("text", "Safe handling: "), ("tag", "safe")], 7, True, 60),
            ([("text", "TEST ONLY - NOT FOR SALE")], 6, True, 0),
        ]
    return [
        ([("text", "WERM TEST LABEL")], 6, True, 45),
        ([("tag", "description")], 8, True, 45),
        ([("text", "PLU: "), ("tag", "plu")], 6, True, 35),
        ([("text", "PRICE: "), ("tag", "amount")], 9, True, 35),
        ([("text", "Type: "), ("tag", "price_type")], 6, False, 30),
        ([("text", "Basis: "), ("tag", "basis")], 6, False, 35),
        ([("text", "Customer: "), ("tag", "customer_name")], 6, False, 30),
        ([("text", "Code: "), ("tag", "customer_code")], 6, False, 35),
        ([("text", "Ingredients: "), ("tag", "ingredients")], 5, False, 35),
        ([("text", "SAFE: "), ("tag", "safe")], 6, True, 35),
        ([("text", "TEST ONLY")], 5, True, 0),
    ]


def write_template(name, filename, width_twips, height_twips, margin_twips):
    lines = make_lines(name)
    xml = document_xml(width_twips, height_twips, lines, 7, margin_twips)
    destination = EXAMPLES / filename
    with ZipFile(SOURCE, "r") as source, ZipFile(destination, "w", ZIP_DEFLATED) as output:
        for item in source.infolist():
            contents = xml if item.filename == "word/document.xml" else source.read(item.filename)
            output.writestr(item, contents)
    with ZipFile(destination, "r") as generated:
        root = ET.fromstring(generated.read("word/document.xml"))
    tags = [
        node.get(f"{{{W_NS}}}val")
        for node in root.findall(".//w:sdtPr/w:tag", {"w": W_NS})
    ]
    page_size = root.find(".//w:sectPr/w:pgSz", {"w": W_NS})
    expected_tags = {value[0] for value in TAGS.values()}
    if len(tags) != len(expected_tags) or set(tags) != expected_tags:
        raise ValueError(f"{destination.name} does not contain every WERM tag.")
    if (int(page_size.get(f"{{{W_NS}}}w")), int(page_size.get(f"{{{W_NS}}}h"))) != (
        width_twips,
        height_twips,
    ):
        raise ValueError(f"{destination.name} has an unexpected page size.")
    return destination


def main():
    if not SOURCE.is_file():
        raise FileNotFoundError(f"Base Word example not found: {SOURCE}")
    templates = (
        ("shipping", "werm-dymo-30256-shipping-test-label.docx", 3330, 5760, 100),
        ("address", "werm-dymo-30252-address-test-label.docx", 1620, 5040, 90),
        ("multipurpose", "werm-dymo-30334-multipurpose-test-label.docx", 1800, 3240, 60),
    )
    outputs = [write_template(*template) for template in templates]
    for output in outputs:
        print(output.relative_to(ROOT))


if __name__ == "__main__":
    main()
