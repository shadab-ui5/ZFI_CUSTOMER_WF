@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'User Auth. Comp Codes, SalesOffice'
define view entity ZFI_I_UserAuthCC
  as select distinct from zfi_cus_wfrules
{
  key approver     as Approver,
      comp_code    as CompanyCode,
      sales_office as SalesOffice

}
where
  active = 'X'
