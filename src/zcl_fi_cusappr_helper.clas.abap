CLASS zcl_fi_cusappr_helper DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS unblock_customer_salesarea
      IMPORTING
        iv_customer TYPE zfi_cus_appr-customer
        iv_salesorg TYPE zfi_cus_appr-sales_org
        iv_distr    TYPE zfi_cus_appr-distr_chan
        iv_division TYPE zfi_cus_appr-division.

    "Generic mail for any level (L1..L4)
    METHODS send_approval_mail
      IMPORTING
        is_header   TYPE zfi_cus_appr
        iv_level    TYPE zfi_cus_apr_his-level_no
        iv_action   TYPE zfi_cus_apr_his-action
        iv_receiver TYPE zfi_cus_wfrules-approver
        iv_email    TYPE zfi_cus_wfrules-email
        iv_comment  TYPE zfi_cus_apr_his-appr_comment OPTIONAL.

    METHODS initial_block_and_notify_l1
      IMPORTING
        is_header TYPE zfi_cus_appr
        iv_cust_group TYPE zfi_cus_wfrules-cust_group.

    "Generic mail for any level (L1..L4)
    METHODS send_mail_to_requester
      IMPORTING
        is_header   TYPE zfi_cus_appr
        iv_level    TYPE zfi_cus_apr_his-level_no
        iv_action   TYPE zfi_cus_apr_his-action
        iv_receiver TYPE zfi_cus_wfrules-approver
        iv_email    TYPE zfi_cus_wfrules-email
        iv_comment  TYPE zfi_cus_apr_his-appr_comment OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.



CLASS ZCL_FI_CUSAPPR_HELPER IMPLEMENTATION.


  METHOD initial_block_and_notify_l1.

    DATA(lo_block) = NEW zcl_fi_bp_block_helper( ).

    lo_block->block_customer_sa( iv_customer = is_header-customer
                                 iv_salesorg = is_header-sales_org
                                 iv_distr = is_header-distr_chan
                                 iv_div = is_header-division ).

    "Read L1 approver & email from ZFI_CUS_WFRULES
    DATA: lv_l1_user  TYPE zfi_cus_wfrules-approver,
          lv_l1_email TYPE string.

    SELECT SINGLE approver, email
      FROM zfi_cus_wfrules
      WHERE comp_code = @is_header-comp_code
        AND sales_office = @is_header-sales_office
        AND cust_group = @iv_cust_group
        AND level_no  = '1'
        AND active    = 'X'
      INTO (@lv_l1_user, @lv_l1_email).

    IF sy-subrc = 0.
      send_approval_mail(
        is_header   = is_header
        iv_level    = '1'
        iv_action   = 'PENDING'
        iv_receiver = lv_l1_user
        iv_email    = lv_l1_email
        iv_comment  = '' ).
    ENDIF.


  ENDMETHOD.


  METHOD send_approval_mail.

    "If no mail is maintained, nothing to do
    IF iv_receiver IS INITIAL.
      RETURN.
    ENDIF.

    "Get requester name (for signature)
    DATA lv_requester_name TYPE string.

    SELECT SINGLE personfullname
      FROM i_businessuserbasic
      WHERE userid = @is_header-requested_by
      INTO @lv_requester_name.

    "Build body
    DATA lv_body TYPE string.

    lv_body =
      |<html><body>| &&
      |<p style="font-family:Calibri;font-size:15;">Dear User,</p>| &&
      |<p>Customer approval requires your action (Level { iv_level }, Action { iv_action }).</p>| &&
      |<p><b>Customer:</b> { is_header-customer } - { is_header-customer_name }</p>| &&
      |<p><b>Company Code:</b> { is_header-comp_code }</p>| &&
      |<p><b>Sales Area:</b> { is_header-sales_org }/{ is_header-distr_chan }/{ is_header-division }</p>| &&
      |<p><b>Sales Office:</b> { is_header-sales_office_desc }({ is_header-sales_office })</p>| &&
      |<p><b>Change Type:</b> { is_header-change_type }</p>| &&
      |<p><b>Current Status:</b> { is_header-status }</p>| &&
      |<p><b>Requested By:</b> { lv_requester_name } ({ is_header-requested_by })</p>|.

    IF iv_comment IS NOT INITIAL.
      lv_body = lv_body &&
        |<p><b>Comment from previous level:</b> { iv_comment }</p>|.
    ENDIF.

    lv_body = lv_body &&
      |<p>Best Regards,</p>| &&
      |<p>SAP S/4HANA Customer Approval Workflow</p>| &&
      |</body></html>|.

    "Send mail
    TRY.
        DATA(lo_mail) = cl_bcs_mail_message=>create_instance( ).

        lo_mail->set_sender( 'Do.Not.Reply@premium-transmission.com' ).

        DATA lv_emailid TYPE zfi_email.
        lv_emailid = iv_email.

        lo_mail->add_recipient( lv_emailid ).



        lo_mail->set_subject(
          |Customer { is_header-customer } - { is_header-customer_name } { is_header-change_type }| ).

        lo_mail->set_main(
          cl_bcs_mail_textpart=>create_instance(
            iv_content      = lv_body
            iv_content_type = 'text/html'
          )
        ).

        lo_mail->send( IMPORTING et_status = DATA(lt_status) ).

      CATCH cx_bcs_mail INTO DATA(lx_mail).

    ENDTRY.


  ENDMETHOD.


  METHOD unblock_customer_salesarea.

    DATA(lo_unblock) = NEW zcl_fi_bp_block_helper( ).

    lo_unblock->unblock_customer_sa( iv_customer = iv_customer
                                     iv_salesorg = iv_salesorg
                                     iv_distr = iv_distr
                                     iv_div = iv_division ).

  ENDMETHOD.


  METHOD send_mail_to_requester.

    "If no mail is maintained, nothing to do
    IF iv_receiver IS INITIAL.
      RETURN.
    ENDIF.

    "Get requester name (for signature)
    DATA lv_requester_name TYPE string.

    SELECT SINGLE personfullname
      FROM i_businessuserbasic
      WHERE userid = @is_header-requested_by
      INTO @lv_requester_name.

    "Build HTML body
    DATA lv_body TYPE string.

    lv_body =
      |<html><body>| &&
      |<p style="font-family:Calibri;font-size:15;">Dear User,</p>| &&
      |<p>Customer approval request is actioned (Level { iv_level }, Action - { iv_action }).</p>| &&
      |<p><b>Customer:</b> { is_header-customer } - { is_header-customer_name }</p>| &&
      |<p><b>Company Code:</b> { is_header-comp_code }</p>| &&
      |<p><b>Sales Area:</b> { is_header-sales_org }/{ is_header-distr_chan }/{ is_header-division }</p>| &&
      |<p><b>Sales Office:</b> { is_header-sales_office_desc }({ is_header-sales_office })</p>| &&
      |<p><b>Change Type:</b> { is_header-change_type }</p>| &&
      |<p><b>Current Status:</b> { iv_action }</p>| &&
      |<p><b>Requested By:</b> { lv_requester_name } ({ is_header-requested_by })</p>|.

    IF iv_comment IS NOT INITIAL.
      lv_body = lv_body &&
        |<p><b>Comment from final level:</b> { iv_comment }</p>|.
    ENDIF.

    lv_body = lv_body &&
      |<p>Best Regards,</p>| &&
      |<p>SAP S/4HANA Customer Approval Workflow</p>| &&
      |</body></html>|.

    "Send mail
    TRY.
        DATA(lo_mail) = cl_bcs_mail_message=>create_instance( ).

        lo_mail->set_sender( 'Do.Not.Reply@premium-transmission.com' ).

        DATA lv_emailid TYPE zfi_email.
        lv_emailid = iv_email.

        lo_mail->add_recipient( lv_emailid ).



        lo_mail->set_subject(
          |Customer { is_header-customer } - { is_header-customer_name } - { iv_action }| ).

        lo_mail->set_main(
          cl_bcs_mail_textpart=>create_instance(
            iv_content      = lv_body
            iv_content_type = 'text/html'
          )
        ).

        lo_mail->send( IMPORTING et_status = DATA(lt_status) ).

      CATCH cx_bcs_mail INTO DATA(lx_mail).

    ENDTRY.


  ENDMETHOD.
ENDCLASS.
