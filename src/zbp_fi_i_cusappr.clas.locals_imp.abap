CLASS lhc_approval DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR approval RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR approval RESULT result.

    METHODS approve FOR MODIFY
      IMPORTING keys   FOR ACTION approval~approve
      RESULT    result.

    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION approval~reject RESULT result.


ENDCLASS.

CLASS lhc_approval IMPLEMENTATION.

  METHOD get_instance_features.

    " Enable features for all instances
    result = VALUE #( FOR key IN keys
                      ( %tky = key-%tky
                        %features-%action-approve = if_abap_behv=>fc-o-enabled
                        %features-%action-reject = if_abap_behv=>fc-o-enabled ) ).

  ENDMETHOD.

  METHOD get_instance_authorizations.

    " Allow all actions
    result = VALUE #( FOR key IN keys
                      ( %tky = key-%tky
                        %update = if_abap_behv=>auth-allowed
                        %action-approve = if_abap_behv=>auth-allowed
                        %action-reject = if_abap_behv=>auth-allowed ) ).

  ENDMETHOD.

  METHOD approve.

    LOOP AT keys INTO DATA(ls_key).

      DATA(lv_success)           = abap_false.
      DATA(lv_current_user)      = cl_abap_context_info=>get_user_technical_name( ).
      DATA(lv_current_timestamp) = utclong_current( ).
      DATA lv_comment           TYPE string.

      IF ls_key-%param IS NOT INITIAL.
        lv_comment = ls_key-%param-comment.
      ELSE.
        lv_comment = ''.
      ENDIF.

      " Get current level from header
      SELECT SINGLE *
        FROM zfi_cus_appr
        WHERE uuid = @ls_key-uuid
        INTO @DATA(ls_appr_details).

      IF sy-subrc = 0.
        IF ls_appr_details-current_approver <> lv_current_user.
          " FAILURE
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-approval.
          APPEND VALUE #(
            %tky = ls_key-%tky
            %msg = new_message(
                     id       = 'ZFI_APPROVAL'
                     number   = '004'
                     severity = if_abap_behv_message=>severity-error
                     v1       = 'Please select a valid request'
                   )
          ) TO reported-approval.
          RETURN.
        ENDIF.

        DATA lv_next_level TYPE n LENGTH 1.

        lv_next_level = ls_appr_details-current_level + 1.

        SELECT SINGLE *
         FROM zfi_cus_wfrules
         WHERE comp_code = @ls_appr_details-comp_code
         AND sales_office = @ls_appr_details-sales_office
         AND cust_group = @ls_appr_details-cust_group
         AND level_no = @lv_next_level
         INTO @DATA(ls_next_level_det).

        IF ls_appr_details-current_level = ls_appr_details-max_level.
          " UPDATE main approval table using SQL
          UPDATE zfi_cus_appr
            SET status = 'APPROVED',
                current_level    = @ls_appr_details-max_level,
                current_approver = @lv_current_user,
                final_approver   = @lv_current_user,
                final_approved_ts = @lv_current_timestamp,
                last_update_ts   = @lv_current_timestamp
            WHERE uuid = @ls_key-uuid.
        ELSE.

          DATA lv_status TYPE zfi_cus_appr-status.

          CASE ls_appr_details-current_level.
            WHEN 1.
              lv_status = |L1 APPROVED, L2 PENDING|.
            WHEN 2.
              lv_status = |L2 APPROVED, L3 PENDING|.
            WHEN 3.
              lv_status = |L3 APPROVED, L4 PENDING|.
            WHEN OTHERS.
              lv_status = |APPROVED|.
          ENDCASE.

          " UPDATE main approval table using SQL
          UPDATE zfi_cus_appr
            SET  status = @lv_status,
                 current_level    = @lv_next_level,
                 current_approver = @ls_next_level_det-approver,
                 last_update_ts   = @lv_current_timestamp
            WHERE uuid = @ls_key-uuid.
        ENDIF.


        IF sy-subrc = 0.

          " INSERT into history table using SQL
          INSERT zfi_cus_apr_his FROM @( VALUE #(
            hist_uuid     = cl_system_uuid=>if_system_uuid_static~create_uuid_x16( )
            parent_uuid   = ls_key-uuid
            level_no      = ls_appr_details-current_level
            action        = 'APPROVED'
            action_by     = lv_current_user
            action_ts     = lv_current_timestamp
            appr_comment  = lv_comment
          ) ).

          IF sy-subrc = 0.
            lv_success = abap_true.
          ENDIF.

        ENDIF.

      ENDIF.

      IF lv_success = abap_true.

        DATA(lo_email) = NEW zcl_fi_cusappr_helper( ).
        IF ls_appr_details-current_level = ls_appr_details-max_level.

          DATA(lo_unblock) = NEW zcl_fi_bp_block_helper( ).
          lo_unblock->unblock_customer_sa( iv_customer = ls_appr_details-customer
                                           iv_distr    = ls_appr_details-distr_chan
                                           iv_div      = ls_appr_details-division
                                           iv_salesorg = ls_appr_details-sales_org ).


          DATA lv_requester_email TYPE string.
          SELECT SINGLE defaultemailaddress
            FROM i_businessuservh
            WHERE userid = @ls_appr_details-requested_by
            INTO @lv_requester_email.

          IF sy-subrc = 0.
            lo_email->send_mail_to_requester( is_header = ls_appr_details
                                              iv_action = 'FINAL APPROVED'
                                              iv_level = ls_appr_details-current_level
                                              iv_receiver = ls_appr_details-requested_by
                                              iv_email = lv_requester_email ).
          ENDIF.


          "Get email id of requester and send email
        ELSE.
          lo_email->send_approval_mail( is_header = ls_appr_details
                                        iv_action = 'PENDING'
                                        iv_level = lv_next_level
                                        iv_receiver = ls_next_level_det-approver
                                        iv_email = ls_next_level_det-email  ).

        ENDIF.

        " SUCCESS MESSAGE (still toast, see popup section below)
        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message(
                   id       = 'ZFI_APPROVAL'
                   number   = '001'
                   severity = if_abap_behv_message=>severity-success
                   v1       = 'Approved Successfully'
                 )
        ) TO reported-approval.

        "--- READ updated entity and return it as action result
        READ ENTITIES OF zfi_i_cusappr IN LOCAL MODE
          ENTITY approval
            ALL FIELDS
            WITH VALUE #( ( %tky = ls_key-%tky ) )
          RESULT DATA(lt_read).

        READ TABLE lt_read INTO DATA(ls_read) INDEX 1.
        IF sy-subrc = 0.
          APPEND VALUE #(
            %tky   = ls_read-%tky
            %param = CORRESPONDING #( ls_read )   " $self result
          ) TO result.
        ENDIF.

      ELSE.

        " FAILURE
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-approval.
        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message(
                   id       = 'ZFI_APPROVAL'
                   number   = '003'
                   severity = if_abap_behv_message=>severity-error
                   v1       = 'Approval failed'
                 )
        ) TO reported-approval.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD reject.

    LOOP AT keys INTO DATA(ls_key).

      DATA(lv_success)           = abap_false.
      DATA(lv_current_user)      = cl_abap_context_info=>get_user_technical_name( ).
      DATA(lv_current_timestamp) = utclong_current( ).
      DATA lv_comment           TYPE string.

      IF ls_key-%param IS NOT INITIAL.
        lv_comment = ls_key-%param-comment.
      ELSE.
        lv_comment = ''.
      ENDIF.

      " Get current level from header
      SELECT SINGLE *
        FROM zfi_cus_appr
        WHERE uuid = @ls_key-uuid
        INTO @DATA(ls_appr_details).

      IF sy-subrc = 0.

        IF ls_appr_details-current_approver <> lv_current_user.
          " FAILURE
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-approval.
          APPEND VALUE #(
            %tky = ls_key-%tky
            %msg = new_message(
                     id       = 'ZFI_APPROVAL'
                     number   = '004'
                     severity = if_abap_behv_message=>severity-error
                     v1       = 'Please select a valid request'
                   )
          ) TO reported-approval.
          RETURN.
        ENDIF.

        DATA lv_next_level TYPE n LENGTH 1.

        lv_next_level = ls_appr_details-current_level + 1.

        SELECT SINGLE *
         FROM zfi_cus_wfrules
         WHERE comp_code = @ls_appr_details-comp_code
         AND sales_office = @ls_appr_details-sales_office
         AND cust_group = @ls_appr_details-cust_group
         AND level_no = @lv_next_level
         INTO @DATA(ls_next_level_det).

        DATA lv_status TYPE zfi_cus_appr-status.

        CASE ls_appr_details-current_level.
          WHEN 1.
            lv_status = |L1 REJECTED|.
          WHEN 2.
            lv_status = |L2 REJECTED|.
          WHEN 3.
            lv_status = |L3 REJECTED|.
          WHEN 4.
            lv_status = |L4 REJECTED|..
        ENDCASE.

        " UPDATE main approval table using SQL
        UPDATE zfi_cus_appr
          SET status = @lv_status,
              current_level    = @ls_appr_details-current_level,
              current_approver = @lv_current_user,
              last_update_ts   = @lv_current_timestamp
          WHERE uuid = @ls_key-uuid.

        IF sy-subrc = 0.

          " INSERT into history table using SQL
          INSERT zfi_cus_apr_his FROM @( VALUE #(
            hist_uuid     = cl_system_uuid=>if_system_uuid_static~create_uuid_x16( )
            parent_uuid   = ls_key-uuid
            level_no      = ls_appr_details-current_level
            action        = 'REJECTED'
            action_by     = lv_current_user
            action_ts     = lv_current_timestamp
            appr_comment  = lv_comment
          ) ).

          IF sy-subrc = 0.
            lv_success = abap_true.
          ENDIF.

        ENDIF.

      ENDIF.

      IF lv_success = abap_true.

        DATA(lo_email) = NEW zcl_fi_cusappr_helper( ).

        DATA lv_requester_email TYPE string.

        SELECT SINGLE defaultemailaddress
          FROM i_businessuservh
          WHERE userid = @ls_appr_details-requested_by
          INTO @lv_requester_email.

        IF sy-subrc = 0.
          lo_email->send_mail_to_requester( is_header = ls_appr_details
                                            iv_action = lv_status
                                            iv_level = ls_appr_details-current_level
                                            iv_receiver = ls_appr_details-requested_by
                                            iv_email = lv_requester_email ).
        ENDIF.


        " SUCCESS MESSAGE (still toast, see popup section below)
        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message(
                   id       = 'ZFI_APPROVAL'
                   number   = '001'
                   severity = if_abap_behv_message=>severity-success
                   v1       = 'Rejected Successfully'
                 )
        ) TO reported-approval.

        "--- READ updated entity and return it as action result
        READ ENTITIES OF zfi_i_cusappr IN LOCAL MODE
          ENTITY approval
            ALL FIELDS
            WITH VALUE #( ( %tky = ls_key-%tky ) )
          RESULT DATA(lt_read).

        READ TABLE lt_read INTO DATA(ls_read) INDEX 1.
        IF sy-subrc = 0.
          APPEND VALUE #(
            %tky   = ls_read-%tky
            %param = CORRESPONDING #( ls_read )   " $self result
          ) TO result.
        ENDIF.

      ELSE.

        " FAILURE
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-approval.
        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message(
                   id       = 'ZFI_APPROVAL'
                   number   = '003'
                   severity = if_abap_behv_message=>severity-error
                   v1       = 'Rejection failed'
                 )
        ) TO reported-approval.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
