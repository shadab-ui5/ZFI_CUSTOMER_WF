CLASS zcl_fi_cusappr_polling DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    METHODS poll.

  PROTECTED SECTION.
  PRIVATE SECTION.


    METHODS get_last_run
      RETURNING VALUE(rv_last_run) TYPE zfi_cus_apr_his-action_ts.

    METHODS update_last_run
      IMPORTING iv_now TYPE zfi_cus_apr_his-action_ts.

    METHODS process_customers
      IMPORTING iv_last_run TYPE zfi_cus_apr_his-action_ts.

    METHODS create_approval_request
      IMPORTING
        iv_customer      TYPE zfi_cus_appr-customer
        iv_customername  TYPE zfi_cus_appr-customer_name
        iv_salesoffice   TYPE zfi_cus_appr-sales_office
        iv_custgroup     TYPE i_customersalesarea-customergroup
        iv_salesgroup    TYPE i_customersalesarea-salesgroup
        iv_region        TYPE zfi_cus_appr-region
        iv_city          TYPE zfi_cus_appr-city
        iv_state         TYPE zfi_cus_appr-state
        iv_postal        TYPE zfi_cus_appr-postal_code
        iv_createdbyuser TYPE i_customer-createdbyuser
        iv_street        TYPE zfi_cus_appr-street
        iv_street2       TYPE zfi_cus_appr-street2
        iv_street3       TYPE zfi_cus_appr-street3
        iv_salesorg      TYPE zfi_cus_appr-sales_org
        iv_distr         TYPE zfi_cus_appr-distr_chan
        iv_div           TYPE zfi_cus_appr-division
        iv_compcode      TYPE zfi_cus_appr-comp_code
        iv_changetype    TYPE zfi_cus_appr-change_type.

ENDCLASS.



CLASS ZCL_FI_CUSAPPR_POLLING IMPLEMENTATION.


  METHOD poll.

    DATA(lv_last_run) = get_last_run( ).

    process_customers(
      iv_last_run = lv_last_run ).

    DATA(lv_now) = utclong_current( ).

    DATA(lv_user_tz) = cl_abap_context_info=>get_user_time_zone( ).
    DATA(lv_date) = cl_abap_context_info=>get_system_date( ).
    DATA(lv_time) = cl_abap_context_info=>get_system_time( ).

    CONVERT UTCLONG lv_now
      INTO DATE lv_date TIME lv_time
      TIME ZONE lv_user_tz. "'UTC'.

    update_last_run( lv_now ).

  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.

    poll( ).

    out->write( |Polling completed successfully.| ).

  ENDMETHOD.


  METHOD create_approval_request.

    DATA lv_uuid_x16  TYPE sysuuid_x16.
    DATA lv_now_utcl  TYPE zfi_cus_appr-requested_ts.
    DATA lv_max_level TYPE zfi_cus_wfrules-level_no.
    DATA lv_l1_appr   TYPE zfi_cus_wfrules-approver.
    DATA lv_l1_email  TYPE zfi_cus_wfrules-email.
    DATA lv_cust_group TYPE zfi_cus_wfrules-cust_group.

    lv_uuid_x16 = cl_system_uuid=>if_system_uuid_static~create_uuid_x16( ).
    lv_now_utcl = utclong_current( ).

    IF iv_custgroup = 'DL'.
      lv_cust_group = 'DEALER'.
    ELSE.
      lv_cust_group = 'DIRECT'.
    ENDIF.

    " determine max level for this company code
    SELECT MAX( level_no )
      FROM zfi_cus_wfrules
      WHERE comp_code = @iv_compcode
        AND sales_office = @iv_salesoffice
        AND cust_group = @lv_cust_group
        AND active    = 'X'
        INTO @lv_max_level.

    IF lv_max_level IS INITIAL.
      lv_max_level = '1'.
    ENDIF.

    " L1 approver
    SELECT SINGLE approver, email
      FROM zfi_cus_wfrules
      WHERE comp_code = @iv_compcode
        AND sales_office = @iv_salesoffice
        AND cust_group = @lv_cust_group
        AND level_no  = '1'
        AND active    = 'X'
        INTO ( @lv_l1_appr, @lv_l1_email ).

    " L1 approver
    SELECT SINGLE approver, email
      FROM zfi_cus_wfrules
      WHERE comp_code = @iv_compcode
        AND sales_office = @iv_salesoffice
        AND cust_group = @lv_cust_group
        AND level_no  = @lv_max_level
        AND active    = 'X'
        INTO ( @DATA(lv_lmax_appr), @DATA(lv_lmax_email) ).

    " Create header record directly in DB
    DATA ls_hdr TYPE zfi_cus_appr.

    SELECT SINGLE salesgroupname
     FROM i_salesgrouptext
     WHERE salesgroup = @iv_salesgroup
     AND language = 'E'
     INTO @DATA(lv_salesgrouptext).

    IF sy-subrc = 0.
      ls_hdr-sales_group = lv_salesgrouptext && |({ iv_salesgroup })|.
    ENDIF.


*    SELECT SINGLE customergroupname
*     FROM i_customergrouptext
*     WHERE customergroup = @iv_custgroup
*     AND language = 'E'
*     INTO @DATA(lv_customergrouptext).

*    IF sy-subrc = 0.
*      ls_hdr-cust_group = lv_customergrouptext && |({ iv_custgroup })|.
*    ENDIF.

    ls_hdr-uuid                 = lv_uuid_x16.
    ls_hdr-customer             = iv_customer.
    ls_hdr-customer_name        = iv_customername.
    ls_hdr-region               = iv_region.
    ls_hdr-city                 = iv_city.
    ls_hdr-state                = iv_state.
    ls_hdr-postal_code          = iv_postal.
    ls_hdr-street               = iv_street.
    ls_hdr-street2              = iv_street2.
    ls_hdr-street3              = iv_street3.
    ls_hdr-sales_org            = iv_salesorg.
    ls_hdr-distr_chan           = iv_distr.
    ls_hdr-division             = iv_div.
    ls_hdr-sales_office         = iv_salesoffice.
    ls_hdr-sales_office_desc    = SWITCH #( ls_hdr-sales_office
                                                WHEN '101' THEN 'North Region'
                                                WHEN '102' THEN 'East Region'
                                                WHEN '103' THEN 'South Region'
                                                WHEN '104' THEN 'West Region'
                                                WHEN '105' THEN 'Central Region'
                                                WHEN '106' THEN 'IO (Interna. Oper.)'
                                                WHEN '107' THEN 'Unit'
                                                WHEN '108' THEN 'Service Center'
                                                WHEN '109' THEN 'Rockwell'
                                                ELSE '' ).

    ls_hdr-cust_group           = lv_cust_group.
    ls_hdr-comp_code            = iv_compcode.
    ls_hdr-change_type          = iv_changetype.
    ls_hdr-status               = 'L1 PENDING'.
    ls_hdr-current_level        = '1'.
    ls_hdr-max_level            = lv_max_level.
    ls_hdr-current_approver     = lv_l1_appr.
    ls_hdr-requested_by         = iv_createdbyuser. "sy-uname.
    ls_hdr-requested_ts         = lv_now_utcl.
    ls_hdr-final_approver       = lv_lmax_appr.
    ls_hdr-last_update_ts       = lv_now_utcl.

    INSERT zfi_cus_appr FROM @ls_hdr.

    " call helper to block customer and send L1 email
    DATA(lo_helper) = NEW zcl_fi_cusappr_helper( ).

    lo_helper->initial_block_and_notify_l1(
      is_header = ls_hdr
      iv_cust_group = lv_cust_group  ).


  ENDMETHOD.


  METHOD get_last_run.


    SELECT SINGLE last_run
      FROM zfi_cus_appr_run
      WHERE id = 'A'
      INTO @rv_last_run.

    IF sy-subrc <> 0.

      DATA lv_now_ul   TYPE zfi_cus_appr_run-last_run.
      DATA lv_date     TYPE d.
      DATA lv_time     TYPE t.

      lv_now_ul = utclong_current( ).

      DATA(lv_user_tz) = cl_abap_context_info=>get_user_time_zone( ).
      " current UTC date / time
      CONVERT UTCLONG lv_now_ul
        INTO DATE lv_date TIME lv_time
        TIME ZONE lv_user_tz. "'UTC'.

      " start same say for first run
      lv_date = lv_date. " - 1.

      " back to UTCLONG
      CONVERT DATE lv_date TIME lv_time
        INTO UTCLONG rv_last_run
        TIME ZONE lv_user_tz.

      INSERT zfi_cus_appr_run FROM @( VALUE #(
        id       = 'A'
        last_run = rv_last_run ) ).

    ENDIF.

  ENDMETHOD.


  METHOD process_customers.

    " Convert last run UTCLONG - Date & Time (UTC)
    DATA lv_last_date TYPE d.
    DATA lv_last_time TYPE t.

    DATA(lv_user_tz) = cl_abap_context_info=>get_user_time_zone( ).
    CONVERT UTCLONG iv_last_run
      INTO DATE lv_last_date TIME lv_last_time
      TIME ZONE lv_user_tz. "'UTC'.

    " Business partners changed since last run

    TYPES: BEGIN OF ty_bp,
             businesspartner TYPE i_businesspartner-businesspartner,
             creationdate    TYPE i_businesspartner-creationdate,
             creationtime    TYPE i_businesspartner-creationtime,
             lastchangedate  TYPE i_businesspartner-lastchangedate,
             lastchangetime  TYPE i_businesspartner-lastchangetime,
           END OF ty_bp.

    DATA lt_bp TYPE STANDARD TABLE OF ty_bp.

*    SELECT businesspartner,
*           lastchangedate,
*           lastchangetime
*      FROM i_businesspartner
*      WHERE lastchangedate  >  @lv_last_date
*         OR ( lastchangedate = @lv_last_date
*              AND lastchangetime >= @lv_last_time )
*      INTO TABLE @lt_bp.
*
*    IF lt_bp IS INITIAL.
*      RETURN.
*    ENDIF.


    SELECT businesspartner,
           creationdate      AS createdondate,
           creationtime    AS createdontime,
           lastchangedate,
           lastchangetime
      FROM i_businesspartner
      WHERE

          ( creationdate      >  @lv_last_date
            OR ( creationdate = @lv_last_date
                 AND creationtime >= @lv_last_time ) )

*          OR
*
*          ( lastchangedate  >  @lv_last_date
*            OR ( lastchangedate = @lv_last_date
*                 AND lastchangetime >= @lv_last_time ) )

      INTO TABLE @lt_bp.

    SORT lt_bp BY businesspartner.
    DELETE ADJACENT DUPLICATES FROM lt_bp COMPARING businesspartner.

    " Map BP -> Customer via I_CustomerToBusinessPartner
    TYPES: BEGIN OF ty_bp_cust,
             customer TYPE i_customertobusinesspartner-customer,
           END OF ty_bp_cust.

    DATA lt_bp_cust TYPE STANDARD TABLE OF ty_bp_cust.

    SELECT customer
      FROM i_customertobusinesspartner
      FOR ALL ENTRIES IN @lt_bp
      WHERE customer = @lt_bp-businesspartner
      INTO TABLE @lt_bp_cust.

    IF lt_bp_cust IS INITIAL.
      RETURN.
    ENDIF.

    " distinct customer list
    TYPES: BEGIN OF ty_customer_id,
             customer TYPE i_customer-customer,
           END OF ty_customer_id.
    DATA lt_customer_id TYPE STANDARD TABLE OF ty_customer_id WITH DEFAULT KEY.

    LOOP AT lt_bp_cust ASSIGNING FIELD-SYMBOL(<ls_bp_cust>).
      APPEND <ls_bp_cust>-customer TO lt_customer_id.
    ENDLOOP.

    SORT lt_customer_id.
    DELETE ADJACENT DUPLICATES FROM lt_customer_id.

    IF lt_customer_id IS INITIAL.
      RETURN.
    ENDIF.

    "Read customer master details
    TYPES: BEGIN OF ty_cust,
             customer      TYPE i_customer-customer,
             customername  TYPE i_customer-customername,
             region        TYPE i_customer-region,
             cityname      TYPE i_customer-cityname,
             postalcode    TYPE i_customer-postalcode,
             createdbyuser TYPE i_customer-createdbyuser,
             streetname    TYPE zfi_i_cusappr-street,
             streetname2   TYPE zfi_i_cusappr-street2,
             streetname3   TYPE zfi_i_cusappr-street3,
           END OF ty_cust.

    DATA lt_cust TYPE STANDARD TABLE OF ty_cust.

    SELECT a~customer,
           a~customername,
           a~region,
           a~cityname,
           a~postalcode,
           a~createdbyuser,
           b~streetname,
           b~streetprefixname1,
           b~streetprefixname2
      FROM i_customer AS a
      INNER JOIN zsd_dom_address AS b
      ON a~customer = b~customer
      FOR ALL ENTRIES IN @lt_customer_id
      WHERE a~customer = @lt_customer_id-customer
      INTO TABLE @lt_cust.

    " Read company codes per customer
    TYPES: BEGIN OF ty_comp,
             customer    TYPE i_customercompany-customer,
             companycode TYPE i_customercompany-companycode,
           END OF ty_comp.

    DATA lt_comp TYPE STANDARD TABLE OF ty_comp.

    SELECT customer,
           companycode
      FROM i_customercompany
      FOR ALL ENTRIES IN @lt_customer_id
      WHERE customer = @lt_customer_id-customer
      INTO TABLE @lt_comp.

    " Read sales areas per customer
    TYPES: BEGIN OF ty_sa,
             customer            TYPE i_customersalesarea-customer,
             salesorganization   TYPE i_customersalesarea-salesorganization,
             distributionchannel TYPE i_customersalesarea-distributionchannel,
             division            TYPE i_customersalesarea-division,
             salesoffice         TYPE i_customersalesarea-salesoffice,
             customergroup       TYPE i_customersalesarea-customergroup,
             salesgroup          TYPE i_customersalesarea-salesgroup,
           END OF ty_sa.

    DATA lt_sa TYPE STANDARD TABLE OF ty_sa.

    SELECT customer,
           salesorganization,
           distributionchannel,
           division,
           salesoffice,
           customergroup,
           salesgroup
      FROM i_customersalesarea
      FOR ALL ENTRIES IN @lt_customer_id
      WHERE customer = @lt_customer_id-customer
      INTO TABLE @lt_sa.

    IF lt_sa IS INITIAL.
      RETURN.
    ENDIF.

    " Loop sales areas & create approval headers
    LOOP AT lt_sa ASSIGNING FIELD-SYMBOL(<ls_sa>).

      " customer details
      READ TABLE lt_cust ASSIGNING FIELD-SYMBOL(<ls_cust>)
           WITH KEY customer = <ls_sa>-customer.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      " take first company code for this customer
      READ TABLE lt_comp ASSIGNING FIELD-SYMBOL(<ls_comp>)
           WITH KEY customer = <ls_sa>-customer.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      SELECT SINGLE uuid
        FROM zfi_cus_appr
        WHERE customer   = @<ls_sa>-customer
          AND sales_org  = @<ls_sa>-salesorganization
          AND distr_chan = @<ls_sa>-distributionchannel
          AND division   = @<ls_sa>-division
*          AND status    <> 'REJECTED'
          AND status    = 'PENDING'
        INTO @DATA(lv_existing_uuid).

      IF sy-subrc = 0.
        CONTINUE.
      ENDIF.

      DATA lv_changetype TYPE zfi_cus_appr-change_type.

      SELECT uuid
        FROM zfi_cus_appr
        WHERE customer   = @<ls_sa>-customer
          AND sales_org  = @<ls_sa>-salesorganization
          AND distr_chan = @<ls_sa>-distributionchannel
          AND division   = @<ls_sa>-division
        INTO TABLE @DATA(lt_existing_uuid).

      IF sy-subrc = 0.
        lv_changetype = 'CHANGE'.
      ELSE.
        lv_changetype = 'CREATE'.
      ENDIF.

      create_approval_request(
        iv_customer      = <ls_sa>-customer
        iv_customername  = <ls_cust>-customername
        iv_region        = <ls_cust>-region
        iv_city          = <ls_cust>-cityname
        iv_state         = <ls_cust>-region
        iv_postal        = <ls_cust>-postalcode
        iv_createdbyuser = <ls_cust>-createdbyuser
        iv_street        = <ls_cust>-streetname
        iv_street2       = <ls_cust>-streetname2
        iv_street3       = <ls_cust>-streetname3
        iv_salesoffice   = <ls_sa>-salesoffice
        iv_custgroup     = <ls_sa>-customergroup
        iv_salesgroup    = <ls_sa>-salesgroup
        iv_salesorg      = <ls_sa>-salesorganization
        iv_distr         = <ls_sa>-distributionchannel
        iv_div           = <ls_sa>-division
        iv_compcode      = <ls_comp>-companycode
        iv_changetype    = lv_changetype ).

    ENDLOOP.

  ENDMETHOD.


  METHOD update_last_run.

    SELECT SINGLE id
      FROM zfi_cus_appr_run
      WHERE id = 'A'
      INTO @DATA(lv_id).

    IF sy-subrc = 0.
      UPDATE zfi_cus_appr_run
        SET last_run = @iv_now
        WHERE id     = 'A'.
    ELSE.
      INSERT zfi_cus_appr_run FROM @( VALUE #(
        id       = 'A'
        last_run = iv_now ) ).
    ENDIF.


  ENDMETHOD.
ENDCLASS.
