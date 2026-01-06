@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'FI: Customer Approval Root'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory:  #S,
    dataClass:     #MIXED
}
define root view entity ZFI_I_CusAppr
  as select from    zfi_cus_appr    as appr

    left outer join zfi_cus_wfrules as auth on  auth.comp_code    = appr.comp_code
                                            and auth.sales_office = appr.sales_office
                                            and auth.cust_group   = appr.cust_group
                                            and auth.approver     = $session.user
                                            and auth.active       = 'X'

  composition [0..*] of ZFI_I_CusAprHis as _History
{
  key appr.uuid              as UUID,

      appr.customer          as Customer,
      appr.customer_name     as CustomerName,
      appr.region            as Region,
      appr.city              as City,
      appr.state             as State,
      appr.postal_code       as PostalCode,
      appr.street            as Street,
      appr.street2           as Street2,
      appr.street3           as Street3,

      appr.sales_org         as SalesOrg,
      appr.distr_chan        as DistrChan,
      appr.division          as Division,
      appr.sales_office      as SalesOffice,
      appr.sales_office_desc as SalesOfficeDesc,
      appr.sales_group       as SalesGroup,
      appr.cust_group        as CustGroup,


      appr.comp_code         as CompanyCode,
      appr.change_type       as ChangeType,
      appr.status            as Status,

      appr.current_level     as CurrentLevel,
      appr.max_level         as MaxLevel,
      appr.current_approver  as CurrentApprover,

      appr.requested_by      as RequestedBy,
      appr.requested_ts      as RequestedOn,

      appr.final_approver    as FinalApprover,
      appr.final_approved_ts as FinalApprovedOn,

      appr.last_update_ts    as LastUpdateOn,

      // authorization check field
      case
        when auth.approver is not null then 'X'
        else ' '
      end                    as IsAuthorized,

      _History
}
