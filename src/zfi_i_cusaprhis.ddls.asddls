@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI: Customer Approval History'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
@UI.createHidden: true
@UI.updateHidden: true
@UI.deleteHidden: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory:  #S,
    dataClass:     #MIXED
}

define view entity ZFI_I_CusAprHis
  as select from zfi_cus_apr_his
  association to parent ZFI_I_CusAppr as _Header on $projection.ParentUUID = _Header.UUID
{
  key hist_uuid    as HistUUID,
      parent_uuid  as ParentUUID,

      level_no     as LevelNo,
      action       as Action,
      action_by    as ActionBy,
      action_ts    as ActionOn,
      appr_comment as ApproverComment,

      _Header
}
