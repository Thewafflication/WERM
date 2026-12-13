# Word Label Template Contract

**Applies to:** WERM 0.1.0 and later

WERM populates a new Word document from the selected `.dotx`, `.dotm`, `.docx`,
or `.docm` file. Each mapped location must be a Word content control whose
`Tag` value exactly matches one of the identifiers below. Tags are
case-sensitive. The content-control title and displayed placeholder text are
not used for matching.

| Required tag | Source | Output rule |
| --- | --- | --- |
| `WERM.Product.PLU` | `Product.PLU` | Stored PLU text, including leading zeroes |
| `WERM.Product.Description` | `Product.Description` | Stored description |
| `WERM.Product.IngredientsStatement` | `Product.IngredientsStatement` | Stored text; blank when absent |
| `WERM.Product.SafeHandlingRequired` | `Product.SafeHandlingRequired` | `YES` or `NO` |
| `WERM.Customer.Code` | `Customer.CustomerCode` | Stored customer code |
| `WERM.Customer.Name` | `Customer.CustomerName` | Stored customer name |
| `WERM.Price.Amount` | Customer price amount and currency | USD as invariant U.S. currency, for example `$12.99`; other currencies as `12.99 CAD` |
| `WERM.Price.Type` | `CustomerProductPrice.PriceType` | Stored price-type text |
| `WERM.Price.Basis` | `CustomerProductPrice.PriceBasis` | Stored text; blank when absent |

All nine tags are required even when an optional database value is blank. A
template missing any required tag is rejected before WERM writes a field or
prints. A tag may occur more than once; WERM writes every matching content
control.

## Authoring checklist

1. Set the document page size, margins, orientation, and table/cell dimensions
   for the exact label stock and printer driver.
2. Insert a plain-text or rich-text content control at each mapped location.
3. In the content-control properties, set `Tag` to the exact controlled value.
4. Leave content editing unlocked. WERM temporarily unlocks contents while
   populating the working document.
5. Save the reviewed source template in a location readable by WERM operators.
6. Run the controlled physical-print test after any layout, Word, driver,
   printer, or stock change.

## Example 59 x 190 mm test label

The [DYMO LabelWriter 450 example template](examples/werm-59x190-test-label.docx)
contains all nine required tags and is marked for test use. Its page size is
58.76 x 190.50 mm, matching the printer driver's 30384 PC Postage 2-Part form
for nominal 59 x 190 mm stock. Use synthetic records and verify the loaded
stock before printing; this layout is an example, not a production-approved
label.

WERM creates no PDF, adds no barcode, does not save the populated working
document, and does not modify the source template during normal printing.
