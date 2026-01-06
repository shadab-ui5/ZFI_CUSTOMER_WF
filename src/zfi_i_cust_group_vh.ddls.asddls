@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Customer Group VH'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.dataCategory: #VALUE_HELP
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define view entity ZFI_I_CUST_GROUP_VH
  as select from I_ControllingArea
{
  key cast( 'DEALER' as abap.char(10) ) as CustomerGroup,
      cast( 'Dealer' as abap.char(20) ) as CustomerGroupText
}

union all

select from I_ControllingArea
{
  key cast( 'DIRECT' as abap.char(10) ) as CustomerGroup,
      cast( 'Direct' as abap.char(20) ) as CustomerGroupText
};
