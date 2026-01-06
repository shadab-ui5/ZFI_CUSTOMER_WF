@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI: Customer Approval Rules'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity zfi_c_cusrules
  provider contract transactional_query
  as projection on ZFI_I_CusRules
{
  key CompCode,
  key LevelNo,
  key SalesOffice,
  key CustomerGroup,
      SalesOfficeDesc,
      Approver,
      Email,
      Active
}
