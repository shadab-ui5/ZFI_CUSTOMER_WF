@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI: Customer Approval Rules'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZFI_I_CusRules
  as select from zfi_cus_wfrules

{
  key comp_code         as CompCode,
  key level_no          as LevelNo,
  key sales_office      as SalesOffice,
  key cust_group        as CustomerGroup,
      sales_office_desc as SalesOfficeDesc,
      approver          as Approver,
      email             as Email,
      active            as Active

}
