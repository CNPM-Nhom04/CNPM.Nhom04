-- Generated from the reviewed MySQL routines and views in ctdt.sql.

-- Re-run scripts/database/convert-mysql-objects.cjs after changing that dump.

CREATE OR REPLACE FUNCTION mysql_date_format(value anyelement, format text) RETURNS text LANGUAGE plpgsql IMMUTABLE STRICT AS $format$
DECLARE
  output text := '';
  i integer := 1;
  token text;
  fmt text := format;
  input_value timestamp := value::text::timestamp;
BEGIN
  WHILE i <= length(fmt) LOOP
    IF substr(fmt, i, 1) = '%' AND i < length(fmt) THEN
      token := substr(fmt, i + 1, 1);
      output := output || CASE token
        WHEN 'Y' THEN to_char(input_value, 'YYYY')
        WHEN 'y' THEN to_char(input_value, 'YY')
        WHEN 'm' THEN to_char(input_value, 'MM')
        WHEN 'c' THEN to_char(input_value, 'FMMM')
        WHEN 'd' THEN to_char(input_value, 'DD')
        WHEN 'e' THEN to_char(input_value, 'FMDD')
        WHEN 'H' THEN to_char(input_value, 'HH24')
        WHEN 'h' THEN to_char(input_value, 'HH12')
        WHEN 'I' THEN to_char(input_value, 'HH12')
        WHEN 'i' THEN to_char(input_value, 'MI')
        WHEN 's' THEN to_char(input_value, 'SS')
        WHEN 'f' THEN to_char(input_value, 'US')
        WHEN 'p' THEN to_char(input_value, 'AM')
        WHEN 'j' THEN to_char(input_value, 'DDD')
        WHEN '%' THEN '%'
        ELSE '%' || token
      END;
      i := i + 2;
    ELSE
      output := output || substr(fmt, i, 1);
      i := i + 1;
    END IF;
  END LOOP;
  RETURN output;
END; $format$;

CREATE OR REPLACE FUNCTION trg_approval_actions_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_requester BIGINT ; BEGIN

  IF NEW.action_type = 'APPROVE' THEN
    SELECT requested_by INTO v_requester FROM approval_requests WHERE id = NEW.approval_request_id;
    IF v_requester = NEW.actor_id THEN
      RAISE EXCEPTION '%', 'E_SELF_APPROVE: the requester cannot approve their own submission (BR-13)';
    END IF;
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_actions_bi ON public.approval_actions;
CREATE TRIGGER trg_approval_actions_bi BEFORE INSERT ON public.approval_actions FOR EACH ROW EXECUTE FUNCTION trg_approval_actions_bi_pg();

CREATE OR REPLACE FUNCTION trg_approval_actions_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: approval_actions is append-only';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_actions_bu ON public.approval_actions;
CREATE TRIGGER trg_approval_actions_bu BEFORE UPDATE ON public.approval_actions FOR EACH ROW EXECUTE FUNCTION trg_approval_actions_bu_pg();

CREATE OR REPLACE FUNCTION trg_approval_actions_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: approval_actions is append-only';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_actions_bd ON public.approval_actions;
CREATE TRIGGER trg_approval_actions_bd BEFORE DELETE ON public.approval_actions FOR EACH ROW EXECUTE FUNCTION trg_approval_actions_bd_pg();

CREATE OR REPLACE FUNCTION trg_approval_requests_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.current_status <> 'PENDING' THEN
    RAISE EXCEPTION '%', 'E_PV_BAD_TRANSITION: a new approval request must start as PENDING';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_requests_bi ON public.approval_requests;
CREATE TRIGGER trg_approval_requests_bi BEFORE INSERT ON public.approval_requests FOR EACH ROW EXECUTE FUNCTION trg_approval_requests_bi_pg();

CREATE OR REPLACE FUNCTION trg_approval_requests_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.current_status <> OLD.current_status THEN
    IF NOT EXISTS (SELECT 1 FROM workflow_transitions WHERE entity_type = 'APPROVAL_REQUEST' AND from_status = OLD.current_status AND to_status = NEW.current_status) THEN
      RAISE EXCEPTION '%', 'E_PV_BAD_TRANSITION: approval request status transition is not allowed';
    END IF;
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_requests_bu ON public.approval_requests;
CREATE TRIGGER trg_approval_requests_bu BEFORE UPDATE ON public.approval_requests FOR EACH ROW EXECUTE FUNCTION trg_approval_requests_bu_pg();

CREATE OR REPLACE FUNCTION trg_approval_request_history_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT(NEW.program_version_id IS NOT DISTINCT FROM OLD.program_version_id) OR NOT(NEW.request_no IS NOT DISTINCT FROM OLD.request_no)
     OR NOT(NEW.requested_by IS NOT DISTINCT FROM OLD.requested_by) OR NOT(NEW.requested_at IS NOT DISTINCT FROM OLD.requested_at)
     THEN RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: request identity is immutable'; END IF;
    IF OLD.current_status <> 'PENDING' AND (
     NOT(NEW.current_status IS NOT DISTINCT FROM OLD.current_status) OR NOT(NEW.completed_at IS NOT DISTINCT FROM OLD.completed_at)
     OR NOT(NEW.review_started_at IS NOT DISTINCT FROM OLD.review_started_at) OR NOT(NEW.reviewing_by IS NOT DISTINCT FROM OLD.reviewing_by)
     OR NOT(NEW.latest_comment IS NOT DISTINCT FROM OLD.latest_comment) OR NOT(NEW.revision IS NOT DISTINCT FROM OLD.revision))
     THEN RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: completed request is immutable'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_request_history_bu ON public.approval_requests;
CREATE TRIGGER trg_approval_request_history_bu BEFORE UPDATE ON public.approval_requests FOR EACH ROW EXECUTE FUNCTION trg_approval_request_history_bu_pg();

CREATE OR REPLACE FUNCTION trg_approval_request_history_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: approval requests retain business history';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_approval_request_history_bd ON public.approval_requests;
CREATE TRIGGER trg_approval_request_history_bd BEFORE DELETE ON public.approval_requests FOR EACH ROW EXECUTE FUNCTION trg_approval_request_history_bd_pg();

CREATE OR REPLACE FUNCTION trg_audit_logs_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: audit_logs is append-only';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_audit_logs_bu ON public.audit_logs;
CREATE TRIGGER trg_audit_logs_bu BEFORE UPDATE ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION trg_audit_logs_bu_pg();

CREATE OR REPLACE FUNCTION trg_audit_logs_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: audit_logs is append-only';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_audit_logs_bd ON public.audit_logs;
CREATE TRIGGER trg_audit_logs_bd BEFORE DELETE ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION trg_audit_logs_bd_pg();

CREATE OR REPLACE FUNCTION trg_course_versions_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT (NEW.course_id IS NOT DISTINCT FROM OLD.course_id AND NEW.version_no IS NOT DISTINCT FROM OLD.version_no AND NEW.course_name IS NOT DISTINCT FROM OLD.course_name AND NEW.english_name IS NOT DISTINCT FROM OLD.english_name AND NEW.credits IS NOT DISTINCT FROM OLD.credits AND NEW.theory_hours IS NOT DISTINCT FROM OLD.theory_hours AND NEW.practice_hours IS NOT DISTINCT FROM OLD.practice_hours AND NEW.description IS NOT DISTINCT FROM OLD.description) THEN
    IF EXISTS (SELECT 1 FROM curriculum_courses cc JOIN program_version_tracks t ON t.id = cc.program_version_track_id JOIN program_versions pv ON pv.id = t.program_version_id WHERE cc.course_version_id = OLD.id AND pv.status <> 'DRAFT') THEN
      RAISE EXCEPTION '%', 'E_COURSE_VERSION_LOCKED: course version is referenced by a non-DRAFT program version; create a new version instead (BR-12)';
    END IF;
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_course_versions_bu ON public.course_versions;
CREATE TRIGGER trg_course_versions_bu BEFORE UPDATE ON public.course_versions FOR EACH ROW EXECUTE FUNCTION trg_course_versions_bu_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_course_plos_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_pv1 BIGINT ; v_pv2 BIGINT ; BEGIN

  
  SELECT t.program_version_id INTO v_pv1 FROM curriculum_courses cc JOIN program_version_tracks t ON t.id = cc.program_version_track_id WHERE cc.id = NEW.curriculum_course_id;
  SELECT program_version_id INTO v_pv2 FROM program_learning_outcomes WHERE id = NEW.plo_id;
  IF v_pv1 IS NULL OR v_pv2 IS NULL OR v_pv1 <> v_pv2 THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: PLO and course belong to different program versions';
  END IF;
  IF fn_pv_editable(v_pv1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_course_plos_bi ON public.curriculum_course_plos;
CREATE TRIGGER trg_curriculum_course_plos_bi BEFORE INSERT ON public.curriculum_course_plos FOR EACH ROW EXECUTE FUNCTION trg_curriculum_course_plos_bi_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_course_plos_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_pv1 BIGINT ; v_pv2 BIGINT ; BEGIN

  
  SELECT t.program_version_id INTO v_pv1 FROM curriculum_courses cc JOIN program_version_tracks t ON t.id = cc.program_version_track_id WHERE cc.id = NEW.curriculum_course_id;
  SELECT program_version_id INTO v_pv2 FROM program_learning_outcomes WHERE id = NEW.plo_id;
  IF v_pv1 IS NULL OR v_pv2 IS NULL OR v_pv1 <> v_pv2 THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: PLO and course belong to different program versions';
  END IF;
  IF fn_pv_editable(v_pv1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_course_plos_bu ON public.curriculum_course_plos;
CREATE TRIGGER trg_curriculum_course_plos_bu BEFORE UPDATE ON public.curriculum_course_plos FOR EACH ROW EXECUTE FUNCTION trg_curriculum_course_plos_bu_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_course_plos_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_pv1 BIGINT ; BEGIN

  SELECT t.program_version_id INTO v_pv1 FROM curriculum_courses cc JOIN program_version_tracks t ON t.id = cc.program_version_track_id WHERE cc.id = OLD.curriculum_course_id;
  IF fn_pv_editable(v_pv1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_course_plos_bd ON public.curriculum_course_plos;
CREATE TRIGGER trg_curriculum_course_plos_bd BEFORE DELETE ON public.curriculum_course_plos FOR EACH ROW EXECUTE FUNCTION trg_curriculum_course_plos_bd_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_courses_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_gtrack BIGINT ; v_course BIGINT ; BEGIN

  
  SELECT program_version_track_id INTO v_gtrack FROM curriculum_groups WHERE id = NEW.curriculum_group_id;
  SELECT course_id INTO v_course FROM course_versions WHERE id = NEW.course_version_id;
  IF v_gtrack IS NULL OR v_gtrack <> NEW.program_version_track_id OR v_course IS NULL OR v_course <> NEW.course_id THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: curriculum_courses.program_version_track_id/course_id do not match group/course_version';
  END IF;
  IF fn_track_editable(NEW.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_courses_bi ON public.curriculum_courses;
CREATE TRIGGER trg_curriculum_courses_bi BEFORE INSERT ON public.curriculum_courses FOR EACH ROW EXECUTE FUNCTION trg_curriculum_courses_bi_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_courses_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_gtrack BIGINT ; v_course BIGINT ; BEGIN

  
  SELECT program_version_track_id INTO v_gtrack FROM curriculum_groups WHERE id = NEW.curriculum_group_id;
  SELECT course_id INTO v_course FROM course_versions WHERE id = NEW.course_version_id;
  IF v_gtrack IS NULL OR v_gtrack <> NEW.program_version_track_id OR v_course IS NULL OR v_course <> NEW.course_id THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: curriculum_courses.program_version_track_id/course_id do not match group/course_version';
  END IF;
  IF fn_track_editable(OLD.program_version_track_id) = 0 OR fn_track_editable(NEW.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_courses_bu ON public.curriculum_courses;
CREATE TRIGGER trg_curriculum_courses_bu BEFORE UPDATE ON public.curriculum_courses FOR EACH ROW EXECUTE FUNCTION trg_curriculum_courses_bu_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_courses_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_track_editable(OLD.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_courses_bd ON public.curriculum_courses;
CREATE TRIGGER trg_curriculum_courses_bd BEFORE DELETE ON public.curriculum_courses FOR EACH ROW EXECUTE FUNCTION trg_curriculum_courses_bd_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_groups_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_ptrack BIGINT ; BEGIN

  IF NEW.parent_group_id IS NOT NULL THEN
    SELECT program_version_track_id INTO v_ptrack FROM curriculum_groups WHERE id = NEW.parent_group_id;
    IF v_ptrack <> NEW.program_version_track_id THEN
      RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: parent group belongs to a different track';
    END IF;
  END IF;
  IF fn_track_editable(NEW.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_groups_bi ON public.curriculum_groups;
CREATE TRIGGER trg_curriculum_groups_bi BEFORE INSERT ON public.curriculum_groups FOR EACH ROW EXECUTE FUNCTION trg_curriculum_groups_bi_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_groups_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_ptrack BIGINT ; BEGIN

  IF NEW.parent_group_id IS NOT NULL THEN
    SELECT program_version_track_id INTO v_ptrack FROM curriculum_groups WHERE id = NEW.parent_group_id;
    IF v_ptrack <> NEW.program_version_track_id THEN
      RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: parent group belongs to a different track';
    END IF;
  END IF;
  IF fn_track_editable(OLD.program_version_track_id) = 0 OR fn_track_editable(NEW.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_groups_bu ON public.curriculum_groups;
CREATE TRIGGER trg_curriculum_groups_bu BEFORE UPDATE ON public.curriculum_groups FOR EACH ROW EXECUTE FUNCTION trg_curriculum_groups_bu_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_groups_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_track_editable(OLD.program_version_track_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_groups_bd ON public.curriculum_groups;
CREATE TRIGGER trg_curriculum_groups_bd BEFORE DELETE ON public.curriculum_groups FOR EACH ROW EXECUTE FUNCTION trg_curriculum_groups_bd_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_prerequisites_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_t1 BIGINT ; v_t2 BIGINT ; BEGIN

  
  SELECT program_version_track_id INTO v_t1 FROM curriculum_courses WHERE id = NEW.curriculum_course_id;
  SELECT program_version_track_id INTO v_t2 FROM curriculum_courses WHERE id = NEW.prerequisite_curriculum_course_id;
  IF v_t1 IS NULL OR v_t2 IS NULL OR v_t1 <> v_t2 THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: prerequisite courses must belong to the same track (BR-07)';
  END IF;
  IF fn_track_editable(v_t1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_prerequisites_bi ON public.curriculum_prerequisites;
CREATE TRIGGER trg_curriculum_prerequisites_bi BEFORE INSERT ON public.curriculum_prerequisites FOR EACH ROW EXECUTE FUNCTION trg_curriculum_prerequisites_bi_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_prerequisites_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_t1 BIGINT ; v_t2 BIGINT ; BEGIN

  
  SELECT program_version_track_id INTO v_t1 FROM curriculum_courses WHERE id = NEW.curriculum_course_id;
  SELECT program_version_track_id INTO v_t2 FROM curriculum_courses WHERE id = NEW.prerequisite_curriculum_course_id;
  IF v_t1 IS NULL OR v_t2 IS NULL OR v_t1 <> v_t2 THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: prerequisite courses must belong to the same track (BR-07)';
  END IF;
  IF fn_track_editable(v_t1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_prerequisites_bu ON public.curriculum_prerequisites;
CREATE TRIGGER trg_curriculum_prerequisites_bu BEFORE UPDATE ON public.curriculum_prerequisites FOR EACH ROW EXECUTE FUNCTION trg_curriculum_prerequisites_bu_pg();

CREATE OR REPLACE FUNCTION trg_curriculum_prerequisites_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_t1 BIGINT ; BEGIN

  SELECT program_version_track_id INTO v_t1 FROM curriculum_courses WHERE id = OLD.curriculum_course_id;
  IF fn_track_editable(v_t1) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_curriculum_prerequisites_bd ON public.curriculum_prerequisites;
CREATE TRIGGER trg_curriculum_prerequisites_bd BEFORE DELETE ON public.curriculum_prerequisites FOR EACH ROW EXECUTE FUNCTION trg_curriculum_prerequisites_bd_pg();

CREATE OR REPLACE FUNCTION trg_grade_detail_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT EXISTS(SELECT 1 FROM student_course_results r JOIN course_registrations cr ON cr.id=NEW.registration_id
     JOIN course_offerings co ON co.id=cr.course_offering_id JOIN grade_policies p ON p.id=NEW.policy_id
     WHERE r.id=NEW.result_id AND cr.student_id=r.student_id AND cr.course_offering_id=r.course_offering_id
      AND co.course_version_id=r.course_version_id AND p.course_offering_id=co.id)
    THEN RAISE EXCEPTION '%', 'Grade detail must match exact registration, offering, version and policy'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_detail_bi ON public.grade_details;
CREATE TRIGGER trg_grade_detail_bi BEFORE INSERT ON public.grade_details FOR EACH ROW EXECUTE FUNCTION trg_grade_detail_bi_pg();

CREATE OR REPLACE FUNCTION trg_grade_detail_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT(NEW.result_id IS NOT DISTINCT FROM OLD.result_id) OR NOT(NEW.registration_id IS NOT DISTINCT FROM OLD.registration_id) OR NOT(NEW.policy_id IS NOT DISTINCT FROM OLD.policy_id)
    THEN RAISE EXCEPTION '%', 'Grade detail identity is immutable'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_detail_bu ON public.grade_details;
CREATE TRIGGER trg_grade_detail_bu BEFORE UPDATE ON public.grade_details FOR EACH ROW EXECUTE FUNCTION trg_grade_detail_bu_pg();

CREATE OR REPLACE FUNCTION trg_grade_detail_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'Grade detail history cannot be deleted';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_detail_bd ON public.grade_details;
CREATE TRIGGER trg_grade_detail_bd BEFORE DELETE ON public.grade_details FOR EACH ROW EXECUTE FUNCTION trg_grade_detail_bd_pg();

CREATE OR REPLACE FUNCTION trg_grade_policy_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT(OLD.course_offering_id IS NOT DISTINCT FROM NEW.course_offering_id) OR EXISTS(SELECT 1 FROM grade_details d WHERE d.policy_id=OLD.id)
    THEN RAISE EXCEPTION '%', 'Grading policy is frozen once grade entries exist'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_policy_bu ON public.grade_policies;
CREATE TRIGGER trg_grade_policy_bu BEFORE UPDATE ON public.grade_policies FOR EACH ROW EXECUTE FUNCTION trg_grade_policy_bu_pg();

CREATE OR REPLACE FUNCTION trg_grade_history_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'Grade revisions are immutable';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_history_bu ON public.grade_revisions;
CREATE TRIGGER trg_grade_history_bu BEFORE UPDATE ON public.grade_revisions FOR EACH ROW EXECUTE FUNCTION trg_grade_history_bu_pg();

CREATE OR REPLACE FUNCTION trg_grade_history_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'Grade revisions cannot be deleted';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grade_history_bd ON public.grade_revisions;
CREATE TRIGGER trg_grade_history_bd BEFORE DELETE ON public.grade_revisions FOR EACH ROW EXECUTE FUNCTION trg_grade_history_bd_pg();

CREATE OR REPLACE FUNCTION trg_grad_event_identity_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.assignment_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM student_program_assignments a WHERE a.id=NEW.assignment_id AND a.program_version_track_id=NEW.track_id)
    THEN RAISE EXCEPTION '%', 'E_GRAD_ASSIGNMENT: track mismatch'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grad_event_identity ON public.graduation_events;
CREATE TRIGGER trg_grad_event_identity BEFORE INSERT ON public.graduation_events FOR EACH ROW EXECUTE FUNCTION trg_grad_event_identity_pg();

CREATE OR REPLACE FUNCTION trg_grad_events_update_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: graduation history is append-only';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grad_events_update ON public.graduation_events;
CREATE TRIGGER trg_grad_events_update BEFORE UPDATE ON public.graduation_events FOR EACH ROW EXECUTE FUNCTION trg_grad_events_update_pg();

CREATE OR REPLACE FUNCTION trg_grad_events_delete_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: graduation history is append-only';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_grad_events_delete ON public.graduation_events;
CREATE TRIGGER trg_grad_events_delete BEFORE DELETE ON public.graduation_events FOR EACH ROW EXECUTE FUNCTION trg_grad_events_delete_pg();

CREATE OR REPLACE FUNCTION trg_org_units_ai_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
INSERT INTO organizational_unit_closure (ancestor_id, descendant_id, depth) VALUES (NEW.id, NEW.id, 0);
  IF NEW.parent_id IS NOT NULL THEN
    INSERT INTO organizational_unit_closure (ancestor_id, descendant_id, depth)
    SELECT c.ancestor_id, NEW.id, c.depth + 1 FROM organizational_unit_closure c WHERE c.descendant_id = NEW.parent_id;
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_org_units_ai ON public.organizational_units;
CREATE TRIGGER trg_org_units_ai AFTER INSERT ON public.organizational_units FOR EACH ROW EXECUTE FUNCTION trg_org_units_ai_pg();

CREATE OR REPLACE FUNCTION trg_org_units_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT (NEW.parent_id IS NOT DISTINCT FROM OLD.parent_id) THEN
    RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: changing parent_id is not supported; rebuild organizational_unit_closure instead';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_org_units_bu ON public.organizational_units;
CREATE TRIGGER trg_org_units_bu BEFORE UPDATE ON public.organizational_units FOR EACH ROW EXECUTE FUNCTION trg_org_units_bu_pg();

CREATE OR REPLACE FUNCTION trg_program_learning_outcomes_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(NEW.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_learning_outcomes_bi ON public.program_learning_outcomes;
CREATE TRIGGER trg_program_learning_outcomes_bi BEFORE INSERT ON public.program_learning_outcomes FOR EACH ROW EXECUTE FUNCTION trg_program_learning_outcomes_bi_pg();

CREATE OR REPLACE FUNCTION trg_program_learning_outcomes_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(OLD.program_version_id) = 0 OR fn_pv_editable(NEW.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_learning_outcomes_bu ON public.program_learning_outcomes;
CREATE TRIGGER trg_program_learning_outcomes_bu BEFORE UPDATE ON public.program_learning_outcomes FOR EACH ROW EXECUTE FUNCTION trg_program_learning_outcomes_bu_pg();

CREATE OR REPLACE FUNCTION trg_program_learning_outcomes_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(OLD.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_learning_outcomes_bd ON public.program_learning_outcomes;
CREATE TRIGGER trg_program_learning_outcomes_bd BEFORE DELETE ON public.program_learning_outcomes FOR EACH ROW EXECUTE FUNCTION trg_program_learning_outcomes_bd_pg();

CREATE OR REPLACE FUNCTION trg_review_documents_request_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.approval_request_id IS NOT NULL AND NOT EXISTS(
    SELECT 1 FROM approval_requests r WHERE r.id=NEW.approval_request_id AND r.program_version_id=NEW.program_version_id AND r.current_status='PENDING')
    THEN RAISE EXCEPTION '%', 'E_REVIEW_DOCUMENT_REQUEST: pending request/version mismatch'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_review_documents_request_bi ON public.program_review_documents;
CREATE TRIGGER trg_review_documents_request_bi BEFORE INSERT ON public.program_review_documents FOR EACH ROW EXECUTE FUNCTION trg_review_documents_request_bi_pg();

CREATE OR REPLACE FUNCTION trg_review_documents_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: review evidence is append-only';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_review_documents_bu ON public.program_review_documents;
CREATE TRIGGER trg_review_documents_bu BEFORE UPDATE ON public.program_review_documents FOR EACH ROW EXECUTE FUNCTION trg_review_documents_bu_pg();

CREATE OR REPLACE FUNCTION trg_review_documents_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: review evidence is append-only';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_review_documents_bd ON public.program_review_documents;
CREATE TRIGGER trg_review_documents_bd BEFORE DELETE ON public.program_review_documents FOR EACH ROW EXECUTE FUNCTION trg_review_documents_bd_pg();

CREATE OR REPLACE FUNCTION trg_review_minutes_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: review evidence is append-only';
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_review_minutes_bu ON public.program_review_minutes;
CREATE TRIGGER trg_review_minutes_bu BEFORE UPDATE ON public.program_review_minutes FOR EACH ROW EXECUTE FUNCTION trg_review_minutes_bu_pg();

CREATE OR REPLACE FUNCTION trg_review_minutes_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: review evidence is append-only';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_review_minutes_bd ON public.program_review_minutes;
CREATE TRIGGER trg_review_minutes_bd BEFORE DELETE ON public.program_review_minutes FOR EACH ROW EXECUTE FUNCTION trg_review_minutes_bd_pg();

CREATE OR REPLACE FUNCTION trg_program_version_tracks_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(NEW.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_version_tracks_bi ON public.program_version_tracks;
CREATE TRIGGER trg_program_version_tracks_bi BEFORE INSERT ON public.program_version_tracks FOR EACH ROW EXECUTE FUNCTION trg_program_version_tracks_bi_pg();

CREATE OR REPLACE FUNCTION trg_program_version_tracks_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(OLD.program_version_id) = 0 OR fn_pv_editable(NEW.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_version_tracks_bu ON public.program_version_tracks;
CREATE TRIGGER trg_program_version_tracks_bu BEFORE UPDATE ON public.program_version_tracks FOR EACH ROW EXECUTE FUNCTION trg_program_version_tracks_bu_pg();

CREATE OR REPLACE FUNCTION trg_program_version_tracks_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF fn_pv_editable(OLD.program_version_id) = 0 THEN
    RAISE EXCEPTION '%', 'E_PV_LOCKED: program version is not editable (only DRAFT/RETURNED)';
  END IF;
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_version_tracks_bd ON public.program_version_tracks;
CREATE TRIGGER trg_program_version_tracks_bd BEFORE DELETE ON public.program_version_tracks FOR EACH ROW EXECUTE FUNCTION trg_program_version_tracks_bd_pg();

CREATE OR REPLACE FUNCTION trg_program_versions_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.status <> 'DRAFT' THEN
    RAISE EXCEPTION '%', 'E_PV_BAD_TRANSITION: a new program version must start as DRAFT';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_versions_bi ON public.program_versions;
CREATE TRIGGER trg_program_versions_bi BEFORE INSERT ON public.program_versions FOR EACH ROW EXECUTE FUNCTION trg_program_versions_bi_pg();

CREATE OR REPLACE FUNCTION trg_program_versions_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.status <> OLD.status THEN
    IF NOT EXISTS (SELECT 1 FROM workflow_transitions WHERE entity_type = 'PROGRAM_VERSION' AND from_status = OLD.status AND to_status = NEW.status) THEN
      RAISE EXCEPTION '%', 'E_PV_BAD_TRANSITION: status transition is not allowed (see workflow_transitions)';
    END IF;
  END IF;
  IF OLD.locked_at IS NOT NULL AND (NEW.locked_at IS NULL OR NEW.program_id <> OLD.program_id OR NEW.cohort_year <> OLD.cohort_year OR NEW.version_code <> OLD.version_code OR NEW.program_name_snapshot <> OLD.program_name_snapshot) THEN
    RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: published program version identity is immutable';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_versions_bu ON public.program_versions;
CREATE TRIGGER trg_program_versions_bu BEFORE UPDATE ON public.program_versions FOR EACH ROW EXECUTE FUNCTION trg_program_versions_bu_pg();

CREATE OR REPLACE FUNCTION trg_program_versions_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: program versions are never physically deleted; use status RETIRED';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_program_versions_bd ON public.program_versions;
CREATE TRIGGER trg_program_versions_bd BEFORE DELETE ON public.program_versions FOR EACH ROW EXECUTE FUNCTION trg_program_versions_bd_pg();

CREATE OR REPLACE FUNCTION trg_student_course_results_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_course BIGINT ; BEGIN

  SELECT course_id INTO v_course FROM course_versions WHERE id = NEW.course_version_id;
  IF v_course IS NULL OR v_course <> NEW.course_id THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: course_id does not match course_version_id';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_student_course_results_bi ON public.student_course_results;
CREATE TRIGGER trg_student_course_results_bi BEFORE INSERT ON public.student_course_results FOR EACH ROW EXECUTE FUNCTION trg_student_course_results_bi_pg();

CREATE OR REPLACE FUNCTION trg_student_course_results_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ DECLARE v_course BIGINT ; BEGIN

  SELECT course_id INTO v_course FROM course_versions WHERE id = NEW.course_version_id;
  IF v_course IS NULL OR v_course <> NEW.course_id THEN
    RAISE EXCEPTION '%', 'E_STRUCT_MISMATCH: course_id does not match course_version_id';
  END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_student_course_results_bu ON public.student_course_results;
CREATE TRIGGER trg_student_course_results_bu BEFORE UPDATE ON public.student_course_results FOR EACH ROW EXECUTE FUNCTION trg_student_course_results_bu_pg();

CREATE OR REPLACE FUNCTION trg_defenses_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT EXISTS(SELECT 1 FROM student_program_assignments a WHERE a.id=NEW.assignment_id
        AND a.student_id=NEW.student_id AND a.program_version_track_id=NEW.program_version_track_id)
      THEN RAISE EXCEPTION '%', 'Defense must match its exact student program assignment'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_defenses_bi ON public.thesis_defenses;
CREATE TRIGGER trg_defenses_bi BEFORE INSERT ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_defenses_bi_pg();

CREATE OR REPLACE FUNCTION trg_defense_topic_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NEW.topic_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM thesis_topics t WHERE t.id=NEW.topic_id AND t.assignment_id=NEW.assignment_id AND t.status='DANG_THUC_HIEN' AND t.title=NEW.thesis_title)
    THEN RAISE EXCEPTION '%', 'Defense must match its approved topic'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_defense_topic_bi ON public.thesis_defenses;
CREATE TRIGGER trg_defense_topic_bi BEFORE INSERT ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_defense_topic_bi_pg();

CREATE OR REPLACE FUNCTION trg_defenses_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF OLD.status<>'CHO_BAO_VE' THEN RAISE EXCEPTION '%', 'Final defense records are immutable'; END IF;
      IF NOT(NEW.student_id IS NOT DISTINCT FROM OLD.student_id) OR NOT(NEW.assignment_id IS NOT DISTINCT FROM OLD.assignment_id)
        OR NOT(NEW.program_version_track_id IS NOT DISTINCT FROM OLD.program_version_track_id)
        OR NOT(NEW.student_name_snapshot IS NOT DISTINCT FROM OLD.student_name_snapshot) OR NOT(NEW.program_name_snapshot IS NOT DISTINCT FROM OLD.program_name_snapshot)
        OR NOT(NEW.thesis_title IS NOT DISTINCT FROM OLD.thesis_title) OR NOT(NEW.defense_date IS NOT DISTINCT FROM OLD.defense_date)
        OR NOT(NEW.location IS NOT DISTINCT FROM OLD.location) OR NOT(NEW.council_chair IS NOT DISTINCT FROM OLD.council_chair)
        OR NOT(NEW.reviewer IS NOT DISTINCT FROM OLD.reviewer) OR NOT(NEW.secretary IS NOT DISTINCT FROM OLD.secretary)
        OR NOT(NEW.passing_score IS NOT DISTINCT FROM OLD.passing_score) OR NOT(NEW.eligibility_note IS NOT DISTINCT FROM OLD.eligibility_note)
        OR NOT(NEW.created_by IS NOT DISTINCT FROM OLD.created_by) OR NOT(NEW.created_at IS NOT DISTINCT FROM OLD.created_at)
      THEN RAISE EXCEPTION '%', 'Cancel and replace a schedule instead of rewriting it'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_defenses_bu ON public.thesis_defenses;
CREATE TRIGGER trg_defenses_bu BEFORE UPDATE ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_defenses_bu_pg();

CREATE OR REPLACE FUNCTION trg_defense_topic_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT(OLD.topic_id IS NOT DISTINCT FROM NEW.topic_id) THEN RAISE EXCEPTION '%', 'Defense topic link is immutable'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_defense_topic_bu ON public.thesis_defenses;
CREATE TRIGGER trg_defense_topic_bu BEFORE UPDATE ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_defense_topic_bu_pg();

CREATE OR REPLACE FUNCTION trg_defenses_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'Defense history cannot be deleted';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_defenses_bd ON public.thesis_defenses;
CREATE TRIGGER trg_defenses_bd BEFORE DELETE ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_defenses_bd_pg();

CREATE OR REPLACE FUNCTION trg_topic_bi_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF NOT EXISTS(SELECT 1 FROM student_program_assignments a JOIN program_version_tracks t ON t.id=a.program_version_track_id
     JOIN program_versions v ON v.id=t.program_version_id JOIN training_programs p ON p.id=v.program_id
     JOIN thesis_supervisors s ON s.id=NEW.supervisor_id AND s.owning_unit_id=p.managing_unit_id WHERE a.id=NEW.assignment_id)
    THEN RAISE EXCEPTION '%', 'Topic supervisor must belong to the program managing unit'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_topic_bi ON public.thesis_topics;
CREATE TRIGGER trg_topic_bi BEFORE INSERT ON public.thesis_topics FOR EACH ROW EXECUTE FUNCTION trg_topic_bi_pg();

CREATE OR REPLACE FUNCTION trg_topic_bu_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
IF OLD.status IN ('HOAN_THANH','DA_HUY') THEN RAISE EXCEPTION '%', 'Final topic history is immutable'; END IF;
    IF NOT(OLD.assignment_id IS NOT DISTINCT FROM NEW.assignment_id) OR NOT(OLD.created_by IS NOT DISTINCT FROM NEW.created_by) OR NOT(OLD.created_at IS NOT DISTINCT FROM NEW.created_at)
      OR NOT(OLD.student_name_snapshot IS NOT DISTINCT FROM NEW.student_name_snapshot) OR NOT(OLD.program_name_snapshot IS NOT DISTINCT FROM NEW.program_name_snapshot)
    THEN RAISE EXCEPTION '%', 'Topic student assignment is immutable'; END IF;
    IF OLD.status='DANG_THUC_HIEN' AND (NOT(OLD.title IS NOT DISTINCT FROM NEW.title) OR NOT(OLD.supervisor_id IS NOT DISTINCT FROM NEW.supervisor_id) OR NOT(OLD.supervisor_name_snapshot IS NOT DISTINCT FROM NEW.supervisor_name_snapshot) OR NOT(OLD.description IS NOT DISTINCT FROM NEW.description))
    THEN RAISE EXCEPTION '%', 'Approved topic content is immutable'; END IF;
    IF NOT EXISTS(SELECT 1 FROM student_program_assignments a JOIN program_version_tracks t ON t.id=a.program_version_track_id
     JOIN program_versions v ON v.id=t.program_version_id JOIN training_programs p ON p.id=v.program_id
     JOIN thesis_supervisors s ON s.id=NEW.supervisor_id AND s.owning_unit_id=p.managing_unit_id WHERE a.id=NEW.assignment_id)
    THEN RAISE EXCEPTION '%', 'Topic supervisor must belong to the program managing unit'; END IF;
RETURN NEW;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_topic_bu ON public.thesis_topics;
CREATE TRIGGER trg_topic_bu BEFORE UPDATE ON public.thesis_topics FOR EACH ROW EXECUTE FUNCTION trg_topic_bu_pg();

CREATE OR REPLACE FUNCTION trg_topic_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'Topic history cannot be deleted';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_topic_bd ON public.thesis_topics;
CREATE TRIGGER trg_topic_bd BEFORE DELETE ON public.thesis_topics FOR EACH ROW EXECUTE FUNCTION trg_topic_bd_pg();

CREATE OR REPLACE FUNCTION trg_users_bd_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ BEGIN
RAISE EXCEPTION '%', 'E_ROW_IMMUTABLE: users are soft-deleted (deleted_at); physical delete is not allowed';
RETURN OLD;
END; $trigger$;
DROP TRIGGER IF EXISTS trg_users_bd ON public.users;
CREATE TRIGGER trg_users_bd BEFORE DELETE ON public.users FOR EACH ROW EXECUTE FUNCTION trg_users_bd_pg();

CREATE OR REPLACE FUNCTION fn_pv_editable(p_pv_id BIGINT ) RETURNS integer LANGUAGE plpgsql STABLE AS $function$ DECLARE v_status VARCHAR(30); BEGIN

  SELECT status INTO v_status FROM program_versions WHERE id = p_pv_id;
  RETURN (CASE WHEN v_status IN ('DRAFT','RETURNED') THEN 1 ELSE 0 END);
END; $function$;

CREATE OR REPLACE FUNCTION fn_track_editable(p_track_id BIGINT ) RETURNS integer LANGUAGE plpgsql STABLE AS $function$ DECLARE v_status VARCHAR(30); BEGIN

  SELECT pv.status INTO v_status FROM program_version_tracks t JOIN program_versions pv ON pv.id = t.program_version_id WHERE t.id = p_track_id;
  RETURN (CASE WHEN v_status IN ('DRAFT','RETURNED') THEN 1 ELSE 0 END);
END; $function$;

DROP VIEW IF EXISTS vw_user_student_access;

DROP VIEW IF EXISTS vw_user_program_access;

DROP VIEW IF EXISTS vw_user_course_access;

DROP VIEW IF EXISTS vw_student_passed_courses;

DROP VIEW IF EXISTS vw_student_curriculum;

DROP VIEW IF EXISTS vw_published_program_versions;

DROP VIEW IF EXISTS vw_program_credit_summary;

DROP VIEW IF EXISTS vw_program_group_summary;

DROP VIEW IF EXISTS vw_program_curriculum;

DROP VIEW IF EXISTS vw_pending_program_approvals;

DROP VIEW IF EXISTS vw_course_offering_capacity;

DROP VIEW IF EXISTS vw_course_blocking_usage;

DROP VIEW IF EXISTS vw_api_program_versions;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'admission_subscriptions' AND column_name = 'education_level_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.admission_subscriptions ALTER COLUMN "education_level_id" TYPE bigint USING "education_level_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'admission_subscriptions' AND column_name = 'major_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.admission_subscriptions ALTER COLUMN "major_id" TYPE bigint USING "major_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'api_access_logs' AND column_name = 'api_client_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.api_access_logs ALTER COLUMN "api_client_id" TYPE bigint USING "api_client_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'api_client_scopes' AND column_name = 'api_client_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.api_client_scopes ALTER COLUMN "api_client_id" TYPE bigint USING "api_client_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'api_client_scopes' AND column_name = 'api_scope_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.api_client_scopes ALTER COLUMN "api_scope_id" TYPE bigint USING "api_scope_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'api_clients' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.api_clients ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'approval_actions' AND column_name = 'actor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.approval_actions ALTER COLUMN "actor_id" TYPE bigint USING "actor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'approval_actions' AND column_name = 'approval_request_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.approval_actions ALTER COLUMN "approval_request_id" TYPE bigint USING "approval_request_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'approval_requests' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.approval_requests ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'approval_requests' AND column_name = 'requested_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.approval_requests ALTER COLUMN "requested_by" TYPE bigint USING "requested_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'approval_requests' AND column_name = 'reviewing_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.approval_requests ALTER COLUMN "reviewing_by" TYPE bigint USING "reviewing_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'audit_logs' AND column_name = 'actor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.audit_logs ALTER COLUMN "actor_id" TYPE bigint USING "actor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'audit_logs' AND column_name = 'scope_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.audit_logs ALTER COLUMN "scope_unit_id" TYPE bigint USING "scope_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'auth_sessions' AND column_name = 'user_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.auth_sessions ALTER COLUMN "user_id" TYPE bigint USING "user_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_offerings' AND column_name = 'course_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_offerings ALTER COLUMN "course_version_id" TYPE bigint USING "course_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_offerings' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_offerings ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_offerings' AND column_name = 'registration_period_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_offerings ALTER COLUMN "registration_period_id" TYPE bigint USING "registration_period_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_outline_versions' AND column_name = 'course_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_outline_versions ALTER COLUMN "course_version_id" TYPE bigint USING "course_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_outline_versions' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_outline_versions ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_registrations' AND column_name = 'course_offering_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_registrations ALTER COLUMN "course_offering_id" TYPE bigint USING "course_offering_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_registrations' AND column_name = 'registered_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_registrations ALTER COLUMN "registered_by" TYPE bigint USING "registered_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_registrations' AND column_name = 'student_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_registrations ALTER COLUMN "student_id" TYPE bigint USING "student_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_versions' AND column_name = 'course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_versions ALTER COLUMN "course_id" TYPE bigint USING "course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'course_versions' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.course_versions ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'courses' AND column_name = 'owning_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.courses ALTER COLUMN "owning_unit_id" TYPE bigint USING "owning_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_course_plos' AND column_name = 'curriculum_course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_course_plos ALTER COLUMN "curriculum_course_id" TYPE bigint USING "curriculum_course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_course_plos' AND column_name = 'plo_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_course_plos ALTER COLUMN "plo_id" TYPE bigint USING "plo_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_courses' AND column_name = 'course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_courses ALTER COLUMN "course_id" TYPE bigint USING "course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_courses' AND column_name = 'course_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_courses ALTER COLUMN "course_version_id" TYPE bigint USING "course_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_courses' AND column_name = 'curriculum_group_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_courses ALTER COLUMN "curriculum_group_id" TYPE bigint USING "curriculum_group_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_courses' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_courses ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_groups' AND column_name = 'parent_group_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_groups ALTER COLUMN "parent_group_id" TYPE bigint USING "parent_group_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_groups' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_groups ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_prerequisites' AND column_name = 'curriculum_course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ALTER COLUMN "curriculum_course_id" TYPE bigint USING "curriculum_course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'curriculum_prerequisites' AND column_name = 'prerequisite_curriculum_course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ALTER COLUMN "prerequisite_curriculum_course_id" TYPE bigint USING "prerequisite_curriculum_course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'education_level_tracks' AND column_name = 'education_level_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.education_level_tracks ALTER COLUMN "education_level_id" TYPE bigint USING "education_level_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'education_level_tracks' AND column_name = 'study_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.education_level_tracks ALTER COLUMN "study_track_id" TYPE bigint USING "study_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_details' AND column_name = 'policy_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_details ALTER COLUMN "policy_id" TYPE bigint USING "policy_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_details' AND column_name = 'registration_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_details ALTER COLUMN "registration_id" TYPE bigint USING "registration_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_details' AND column_name = 'result_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_details ALTER COLUMN "result_id" TYPE bigint USING "result_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_policies' AND column_name = 'course_offering_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_policies ALTER COLUMN "course_offering_id" TYPE bigint USING "course_offering_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_policies' AND column_name = 'updated_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_policies ALTER COLUMN "updated_by" TYPE bigint USING "updated_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_revisions' AND column_name = 'actor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_revisions ALTER COLUMN "actor_id" TYPE bigint USING "actor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'grade_revisions' AND column_name = 'result_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.grade_revisions ALTER COLUMN "result_id" TYPE bigint USING "result_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_events' AND column_name = 'actor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_events ALTER COLUMN "actor_id" TYPE bigint USING "actor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_events' AND column_name = 'assignment_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_events ALTER COLUMN "assignment_id" TYPE bigint USING "assignment_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_events' AND column_name = 'track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_events ALTER COLUMN "track_id" TYPE bigint USING "track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_evidence' AND column_name = 'assignment_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_evidence ALTER COLUMN "assignment_id" TYPE bigint USING "assignment_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_evidence' AND column_name = 'verified_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_evidence ALTER COLUMN "verified_by" TYPE bigint USING "verified_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_policies' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_policies ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'graduation_policies' AND column_name = 'updated_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.graduation_policies ALTER COLUMN "updated_by" TYPE bigint USING "updated_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'import_batches' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.import_batches ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'import_errors' AND column_name = 'import_row_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.import_errors ALTER COLUMN "import_row_id" TYPE bigint USING "import_row_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'import_rows' AND column_name = 'import_batch_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.import_rows ALTER COLUMN "import_batch_id" TYPE bigint USING "import_batch_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'majors' AND column_name = 'organizational_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.majors ALTER COLUMN "organizational_unit_id" TYPE bigint USING "organizational_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'notification_deliveries' AND column_name = 'notification_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.notification_deliveries ALTER COLUMN "notification_id" TYPE bigint USING "notification_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'notifications' AND column_name = 'receiver_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.notifications ALTER COLUMN "receiver_id" TYPE bigint USING "receiver_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'notifications' AND column_name = 'sender_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.notifications ALTER COLUMN "sender_id" TYPE bigint USING "sender_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'organizational_unit_closure' AND column_name = 'ancestor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.organizational_unit_closure ALTER COLUMN "ancestor_id" TYPE bigint USING "ancestor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'organizational_unit_closure' AND column_name = 'descendant_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.organizational_unit_closure ALTER COLUMN "descendant_id" TYPE bigint USING "descendant_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'organizational_units' AND column_name = 'parent_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.organizational_units ALTER COLUMN "parent_id" TYPE bigint USING "parent_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'password_reset_tokens' AND column_name = 'user_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.password_reset_tokens ALTER COLUMN "user_id" TYPE bigint USING "user_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_catalog_sources' AND column_name = 'program_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_catalog_sources ALTER COLUMN "program_id" TYPE bigint USING "program_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_learning_outcomes' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_learning_outcomes ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_review_documents' AND column_name = 'approval_request_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_review_documents ALTER COLUMN "approval_request_id" TYPE bigint USING "approval_request_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_review_documents' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_review_documents ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_review_documents' AND column_name = 'uploaded_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_review_documents ALTER COLUMN "uploaded_by" TYPE bigint USING "uploaded_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_review_minutes' AND column_name = 'approval_request_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_review_minutes ALTER COLUMN "approval_request_id" TYPE bigint USING "approval_request_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_review_minutes' AND column_name = 'recorded_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_review_minutes ALTER COLUMN "recorded_by" TYPE bigint USING "recorded_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_ui_details' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_ui_details ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_version_sources' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_version_sources ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_version_tracks' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_version_tracks ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_version_tracks' AND column_name = 'study_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_version_tracks ALTER COLUMN "study_track_id" TYPE bigint USING "study_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_versions' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_versions ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_versions' AND column_name = 'program_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_versions ALTER COLUMN "program_id" TYPE bigint USING "program_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'program_versions' AND column_name = 'source_program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.program_versions ALTER COLUMN "source_program_version_id" TYPE bigint USING "source_program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'public_documents' AND column_name = 'updated_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.public_documents ALTER COLUMN "updated_by" TYPE bigint USING "updated_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_period_rules' AND column_name = 'registration_period_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_period_rules ALTER COLUMN "registration_period_id" TYPE bigint USING "registration_period_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_period_scopes' AND column_name = 'education_level_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_period_scopes ALTER COLUMN "education_level_id" TYPE bigint USING "education_level_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_period_scopes' AND column_name = 'major_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_period_scopes ALTER COLUMN "major_id" TYPE bigint USING "major_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_period_scopes' AND column_name = 'program_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_period_scopes ALTER COLUMN "program_version_id" TYPE bigint USING "program_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_period_scopes' AND column_name = 'registration_period_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_period_scopes ALTER COLUMN "registration_period_id" TYPE bigint USING "registration_period_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_periods' AND column_name = 'academic_term_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_periods ALTER COLUMN "academic_term_id" TYPE bigint USING "academic_term_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'registration_periods' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.registration_periods ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'role_permissions' AND column_name = 'permission_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.role_permissions ALTER COLUMN "permission_id" TYPE bigint USING "permission_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'role_permissions' AND column_name = 'role_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.role_permissions ALTER COLUMN "role_id" TYPE bigint USING "role_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_class_memberships' AND column_name = 'class_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_class_memberships ALTER COLUMN "class_id" TYPE bigint USING "class_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_class_memberships' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_class_memberships ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_class_memberships' AND column_name = 'student_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_class_memberships ALTER COLUMN "student_id" TYPE bigint USING "student_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_classes' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_classes ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_classes' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_classes ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_course_results' AND column_name = 'course_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_course_results ALTER COLUMN "course_id" TYPE bigint USING "course_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_course_results' AND column_name = 'course_offering_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_course_results ALTER COLUMN "course_offering_id" TYPE bigint USING "course_offering_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_course_results' AND column_name = 'course_version_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_course_results ALTER COLUMN "course_version_id" TYPE bigint USING "course_version_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_course_results' AND column_name = 'recorded_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_course_results ALTER COLUMN "recorded_by" TYPE bigint USING "recorded_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_course_results' AND column_name = 'student_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_course_results ALTER COLUMN "student_id" TYPE bigint USING "student_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_program_assignments' AND column_name = 'assigned_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_program_assignments ALTER COLUMN "assigned_by" TYPE bigint USING "assigned_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_program_assignments' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_program_assignments ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'student_program_assignments' AND column_name = 'student_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.student_program_assignments ALTER COLUMN "student_id" TYPE bigint USING "student_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'students' AND column_name = 'organizational_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.students ALTER COLUMN "organizational_unit_id" TYPE bigint USING "organizational_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'students' AND column_name = 'user_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.students ALTER COLUMN "user_id" TYPE bigint USING "user_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'system_settings' AND column_name = 'updated_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.system_settings ALTER COLUMN "updated_by" TYPE bigint USING "updated_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defense_levels' AND column_name = 'education_level_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defense_levels ALTER COLUMN "education_level_id" TYPE bigint USING "education_level_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'assignment_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "assignment_id" TYPE bigint USING "assignment_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'cancelled_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "cancelled_by" TYPE bigint USING "cancelled_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'graded_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "graded_by" TYPE bigint USING "graded_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'program_version_track_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "program_version_track_id" TYPE bigint USING "program_version_track_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'student_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "student_id" TYPE bigint USING "student_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_defenses' AND column_name = 'topic_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_defenses ALTER COLUMN "topic_id" TYPE bigint USING "topic_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_supervisors' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_supervisors ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_supervisors' AND column_name = 'owning_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_supervisors ALTER COLUMN "owning_unit_id" TYPE bigint USING "owning_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'assignment_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "assignment_id" TYPE bigint USING "assignment_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'cancelled_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "cancelled_by" TYPE bigint USING "cancelled_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'completed_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "completed_by" TYPE bigint USING "completed_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'created_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "created_by" TYPE bigint USING "created_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'reviewed_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "reviewed_by" TYPE bigint USING "reviewed_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'thesis_topics' AND column_name = 'supervisor_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.thesis_topics ALTER COLUMN "supervisor_id" TYPE bigint USING "supervisor_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'training_programs' AND column_name = 'education_level_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.training_programs ALTER COLUMN "education_level_id" TYPE bigint USING "education_level_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'training_programs' AND column_name = 'major_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.training_programs ALTER COLUMN "major_id" TYPE bigint USING "major_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'training_programs' AND column_name = 'managing_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.training_programs ALTER COLUMN "managing_unit_id" TYPE bigint USING "managing_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_roles' AND column_name = 'assigned_by' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_roles ALTER COLUMN "assigned_by" TYPE bigint USING "assigned_by"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_roles' AND column_name = 'role_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_roles ALTER COLUMN "role_id" TYPE bigint USING "role_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_roles' AND column_name = 'user_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_roles ALTER COLUMN "user_id" TYPE bigint USING "user_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_scopes' AND column_name = 'major_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_scopes ALTER COLUMN "major_id" TYPE bigint USING "major_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_scopes' AND column_name = 'organizational_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_scopes ALTER COLUMN "organizational_unit_id" TYPE bigint USING "organizational_unit_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_scopes' AND column_name = 'program_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_scopes ALTER COLUMN "program_id" TYPE bigint USING "program_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'user_scopes' AND column_name = 'user_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.user_scopes ALTER COLUMN "user_id" TYPE bigint USING "user_id"::bigint;
  END IF;
END; $type_change$;

DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'organizational_unit_id' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.users ALTER COLUMN "organizational_unit_id" TYPE bigint USING "organizational_unit_id"::bigint;
  END IF;
END; $type_change$;

CREATE OR REPLACE FUNCTION trg_admission_subscriptions_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_admission_subscriptions_mysql_auto_update ON public.admission_subscriptions;
CREATE TRIGGER trg_admission_subscriptions_mysql_auto_update BEFORE UPDATE ON public.admission_subscriptions FOR EACH ROW EXECUTE FUNCTION trg_admission_subscriptions_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_course_offerings_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_course_offerings_mysql_auto_update ON public.course_offerings;
CREATE TRIGGER trg_course_offerings_mysql_auto_update BEFORE UPDATE ON public.course_offerings FOR EACH ROW EXECUTE FUNCTION trg_course_offerings_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_course_outline_versions_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_course_outline_versions_mysql_auto_update ON public.course_outline_versions;
CREATE TRIGGER trg_course_outline_versions_mysql_auto_update BEFORE UPDATE ON public.course_outline_versions FOR EACH ROW EXECUTE FUNCTION trg_course_outline_versions_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_courses_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_courses_mysql_auto_update ON public.courses;
CREATE TRIGGER trg_courses_mysql_auto_update BEFORE UPDATE ON public.courses FOR EACH ROW EXECUTE FUNCTION trg_courses_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_grade_policies_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_grade_policies_mysql_auto_update ON public.grade_policies;
CREATE TRIGGER trg_grade_policies_mysql_auto_update BEFORE UPDATE ON public.grade_policies FOR EACH ROW EXECUTE FUNCTION trg_grade_policies_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_knowledge_blocks_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_knowledge_blocks_mysql_auto_update ON public.knowledge_blocks;
CREATE TRIGGER trg_knowledge_blocks_mysql_auto_update BEFORE UPDATE ON public.knowledge_blocks FOR EACH ROW EXECUTE FUNCTION trg_knowledge_blocks_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_majors_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_majors_mysql_auto_update ON public.majors;
CREATE TRIGGER trg_majors_mysql_auto_update BEFORE UPDATE ON public.majors FOR EACH ROW EXECUTE FUNCTION trg_majors_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_organizational_units_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_organizational_units_mysql_auto_update ON public.organizational_units;
CREATE TRIGGER trg_organizational_units_mysql_auto_update BEFORE UPDATE ON public.organizational_units FOR EACH ROW EXECUTE FUNCTION trg_organizational_units_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_program_versions_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_program_versions_mysql_auto_update ON public.program_versions;
CREATE TRIGGER trg_program_versions_mysql_auto_update BEFORE UPDATE ON public.program_versions FOR EACH ROW EXECUTE FUNCTION trg_program_versions_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_public_documents_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_public_documents_mysql_auto_update ON public.public_documents;
CREATE TRIGGER trg_public_documents_mysql_auto_update BEFORE UPDATE ON public.public_documents FOR EACH ROW EXECUTE FUNCTION trg_public_documents_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_registration_periods_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_registration_periods_mysql_auto_update ON public.registration_periods;
CREATE TRIGGER trg_registration_periods_mysql_auto_update BEFORE UPDATE ON public.registration_periods FOR EACH ROW EXECUTE FUNCTION trg_registration_periods_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_student_classes_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_student_classes_mysql_auto_update ON public.student_classes;
CREATE TRIGGER trg_student_classes_mysql_auto_update BEFORE UPDATE ON public.student_classes FOR EACH ROW EXECUTE FUNCTION trg_student_classes_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_students_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_students_mysql_auto_update ON public.students;
CREATE TRIGGER trg_students_mysql_auto_update BEFORE UPDATE ON public.students FOR EACH ROW EXECUTE FUNCTION trg_students_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_system_settings_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_system_settings_mysql_auto_update ON public.system_settings;
CREATE TRIGGER trg_system_settings_mysql_auto_update BEFORE UPDATE ON public.system_settings FOR EACH ROW EXECUTE FUNCTION trg_system_settings_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_thesis_defenses_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_thesis_defenses_mysql_auto_update ON public.thesis_defenses;
CREATE TRIGGER trg_thesis_defenses_mysql_auto_update BEFORE UPDATE ON public.thesis_defenses FOR EACH ROW EXECUTE FUNCTION trg_thesis_defenses_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_thesis_topics_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_thesis_topics_mysql_auto_update ON public.thesis_topics;
CREATE TRIGGER trg_thesis_topics_mysql_auto_update BEFORE UPDATE ON public.thesis_topics FOR EACH ROW EXECUTE FUNCTION trg_thesis_topics_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_training_programs_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_training_programs_mysql_auto_update ON public.training_programs;
CREATE TRIGGER trg_training_programs_mysql_auto_update BEFORE UPDATE ON public.training_programs FOR EACH ROW EXECUTE FUNCTION trg_training_programs_mysql_auto_update_fn();

CREATE OR REPLACE FUNCTION trg_users_mysql_auto_update_fn() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY['updated_at']) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['updated_at']) THEN
    NEW."updated_at" := CURRENT_TIMESTAMP;
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS trg_users_mysql_auto_update ON public.users;
CREATE TRIGGER trg_users_mysql_auto_update BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION trg_users_mysql_auto_update_fn();

CREATE OR REPLACE VIEW vw_api_program_versions WITH (security_invoker = true) AS select pv.id AS program_version_id,p.program_code AS program_code,pv.version_code AS version_code,pv.program_name_snapshot AS program_name,pv.cohort_year AS cohort_year,pv.status AS status,el.level_code AS level_code,m.major_code AS major_code,pv.published_at AS published_at,pv.archived_at AS archived_at from (((program_versions pv join training_programs p on(p.id = pv.program_id)) join education_levels el on(el.id = p.education_level_id)) join majors m on(m.id = p.major_id)) where pv.status in ('PUBLISHED','ARCHIVED');

CREATE OR REPLACE VIEW vw_course_blocking_usage WITH (security_invoker = true) AS select distinct cc.course_id AS course_id,pv.id AS program_version_id,pv.version_code AS version_code,pv.status AS status from ((curriculum_courses cc join program_version_tracks t on(t.id = cc.program_version_track_id)) join program_versions pv on(pv.id = t.program_version_id)) where pv.status in ('DRAFT','SUBMITTED','REVIEWING','RETURNED','PUBLISHED');

CREATE OR REPLACE VIEW vw_course_offering_capacity WITH (security_invoker = true) AS select co.id AS course_offering_id,co.class_code AS class_code,co.capacity AS capacity,co.minimum_capacity AS minimum_capacity,co.status AS status,count(case when cr.status = 'REGISTERED' then 1 end) AS current_enrollment,co.capacity - count(case when cr.status = 'REGISTERED' then 1 end) AS remaining_capacity from (course_offerings co left join course_registrations cr on(cr.course_offering_id = co.id)) group by co.id,co.class_code,co.capacity,co.minimum_capacity,co.status;

CREATE OR REPLACE VIEW vw_pending_program_approvals WITH (security_invoker = true) AS select ar.id AS approval_request_id,ar.request_no AS request_no,ar.requested_at AS requested_at,ar.requested_by AS requested_by,ar.next_reminder_at AS next_reminder_at,ar.reminder_count AS reminder_count,pv.id AS program_version_id,pv.version_code AS version_code,pv.cohort_year AS cohort_year,p.id AS program_id,p.program_code AS program_code,p.managing_unit_id AS managing_unit_id,pv.program_name_snapshot AS program_name,pv.status AS program_version_status from ((approval_requests ar join program_versions pv on(pv.id = ar.program_version_id)) join training_programs p on(p.id = pv.program_id)) where ar.current_status = 'PENDING';

CREATE OR REPLACE VIEW vw_program_curriculum WITH (security_invoker = true) AS select pv.id AS program_version_id,p.program_code AS program_code,pv.version_code AS version_code,pv.cohort_year AS cohort_year,pv.status AS program_version_status,pvt.id AS program_version_track_id,pvt.track_code_snapshot AS track_code,pvt.track_name_snapshot AS track_name,cg.id AS curriculum_group_id,cg.parent_group_id AS parent_group_id,cg.group_code AS group_code,cg.group_name AS group_name,cg.minimum_credits AS minimum_credits,cg.maximum_credits AS maximum_credits,cc.id AS curriculum_course_id,cc.course_id AS course_id,c.course_code AS course_code,cv.id AS course_version_id,cv.version_no AS course_version_no,cv.course_name AS course_name,cv.credits AS credits,cc.requirement_type AS requirement_type,cc.suggested_semester AS suggested_semester,cc.display_order AS course_display_order from ((((((program_versions pv join training_programs p on(p.id = pv.program_id)) join program_version_tracks pvt on(pvt.program_version_id = pv.id)) join curriculum_groups cg on(cg.program_version_track_id = pvt.id)) join curriculum_courses cc on(cc.curriculum_group_id = cg.id)) join course_versions cv on(cv.id = cc.course_version_id)) join courses c on(c.id = cc.course_id));

CREATE OR REPLACE VIEW vw_program_group_summary WITH (security_invoker = true) AS select cg.id AS curriculum_group_id,cg.program_version_track_id AS program_version_track_id,cg.parent_group_id AS parent_group_id,cg.group_code AS group_code,cg.minimum_credits AS minimum_credits,cg.maximum_credits AS maximum_credits,count(cc.id) AS course_count,coalesce(sum(case when cc.requirement_type = 'REQUIRED' then cv.credits end),0) AS required_credits,coalesce(sum(case when cc.requirement_type = 'ELECTIVE' then cv.credits end),0) AS elective_offered_credits,coalesce(sum(cv.credits),0) AS offered_credits,case when cg.minimum_credits > coalesce(sum(case when cc.requirement_type = 'REQUIRED' then cv.credits end),0) then cg.minimum_credits - coalesce(sum(case when cc.requirement_type = 'REQUIRED' then cv.credits end),0) else 0 end AS elective_needed_credits from ((curriculum_groups cg left join curriculum_courses cc on(cc.curriculum_group_id = cg.id)) left join course_versions cv on(cv.id = cc.course_version_id)) group by cg.id,cg.program_version_track_id,cg.parent_group_id,cg.group_code,cg.minimum_credits,cg.maximum_credits;

CREATE OR REPLACE VIEW vw_program_credit_summary WITH (security_invoker = true) AS select pvt.id AS program_version_track_id,pvt.program_version_id AS program_version_id,pvt.track_code_snapshot AS track_code,pvt.required_total_credits AS required_total_credits,el.id AS education_level_id,el.min_total_credits AS min_total_credits,el.max_total_credits AS max_total_credits,el.min_elective_ratio AS min_elective_ratio,el.max_elective_ratio AS max_elective_ratio,coalesce(sum(case when gs.parent_group_id is null then gs.minimum_credits end),0) AS root_minimum_credits,coalesce(sum(case when gs.course_count > 0 then gs.elective_needed_credits end),0) AS elective_needed_credits,coalesce(sum(case when gs.course_count > 0 and (gs.required_credits > gs.minimum_credits or gs.offered_credits < gs.minimum_credits) then 1 else 0 end),0) AS bad_group_count,case when pvt.required_total_credits > 0 then round(100.0 * coalesce(sum(case when gs.course_count > 0 then gs.elective_needed_credits end),0) / pvt.required_total_credits,2) else NULL end AS elective_ratio_pct from ((((program_version_tracks pvt join program_versions pv on(pv.id = pvt.program_version_id)) join training_programs p on(p.id = pv.program_id)) join education_levels el on(el.id = p.education_level_id)) left join vw_program_group_summary gs on(gs.program_version_track_id = pvt.id)) group by pvt.id,pvt.program_version_id,pvt.track_code_snapshot,pvt.required_total_credits,el.id,el.min_total_credits,el.max_total_credits,el.min_elective_ratio,el.max_elective_ratio;

CREATE OR REPLACE VIEW vw_published_program_versions WITH (security_invoker = true) AS select pv.id AS program_version_id,p.id AS program_id,p.program_code AS program_code,pv.version_code AS version_code,pv.program_name_snapshot AS program_name,pv.cohort_year AS cohort_year,el.level_code AS level_code,el.level_name AS level_name,m.major_code AS major_code,m.major_name AS major_name,ou.unit_code AS managing_unit_code,ou.unit_name AS managing_unit_name,p.managing_unit_id AS managing_unit_id,pv.effective_from AS effective_from,pv.effective_to AS effective_to,pv.published_at AS published_at from ((((program_versions pv join training_programs p on(p.id = pv.program_id)) join education_levels el on(el.id = p.education_level_id)) join majors m on(m.id = p.major_id)) join organizational_units ou on(ou.id = p.managing_unit_id)) where pv.status = 'PUBLISHED';

CREATE OR REPLACE VIEW vw_student_curriculum WITH (security_invoker = true) AS select s.id AS student_id,s.student_code AS student_code,s.user_id AS user_id,spa.id AS assignment_id,pvt.id AS program_version_track_id,pv.id AS program_version_id,p.program_code AS program_code,pv.version_code AS version_code,pv.cohort_year AS cohort_year,pv.status AS program_version_status,pvt.track_code_snapshot AS track_code,cg.group_code AS group_code,cg.group_name AS group_name,cc.id AS curriculum_course_id,cc.course_id AS course_id,c.course_code AS course_code,cv.id AS course_version_id,cv.course_name AS course_name,cv.credits AS credits,cc.requirement_type AS requirement_type from ((((((((students s join student_program_assignments spa on(spa.student_id = s.id and spa.assignment_status = 'ACTIVE')) join program_version_tracks pvt on(pvt.id = spa.program_version_track_id)) join program_versions pv on(pv.id = pvt.program_version_id and pv.status in ('PUBLISHED','ARCHIVED'))) join training_programs p on(p.id = pv.program_id)) join curriculum_groups cg on(cg.program_version_track_id = pvt.id)) join curriculum_courses cc on(cc.curriculum_group_id = cg.id)) join course_versions cv on(cv.id = cc.course_version_id)) join courses c on(c.id = cc.course_id));

CREATE OR REPLACE VIEW vw_student_passed_courses WITH (security_invoker = true) AS select distinct student_course_results.student_id AS student_id,student_course_results.course_id AS course_id from student_course_results where student_course_results.result_status in ('PASSED','EXEMPTED');

CREATE OR REPLACE VIEW vw_user_course_access WITH (security_invoker = true) AS select us.user_id AS user_id,c.id AS course_id from (user_scopes us join courses c on(us.scope_type = 'GLOBAL')) union select us.user_id AS user_id,c.id AS id from ((user_scopes us join organizational_unit_closure oc on(oc.ancestor_id = us.organizational_unit_id)) join courses c on(c.owning_unit_id = oc.descendant_id)) where us.scope_type = 'ORG_UNIT';

CREATE OR REPLACE VIEW vw_user_program_access WITH (security_invoker = true) AS select us.user_id AS user_id,p.id AS program_id from (user_scopes us join training_programs p on(us.scope_type = 'GLOBAL')) union select us.user_id AS user_id,p.id AS id from ((user_scopes us join organizational_unit_closure c on(c.ancestor_id = us.organizational_unit_id)) join training_programs p on(p.managing_unit_id = c.descendant_id)) where us.scope_type = 'ORG_UNIT' union select us.user_id AS user_id,p.id AS id from (user_scopes us join training_programs p on(p.major_id = us.major_id)) where us.scope_type = 'MAJOR' union select us.user_id AS user_id,us.program_id AS program_id from user_scopes us where us.scope_type = 'PROGRAM';

CREATE OR REPLACE VIEW vw_user_student_access WITH (security_invoker = true) AS select us.user_id AS user_id,s.id AS student_id from (user_scopes us join students s on(us.scope_type = 'GLOBAL')) union select us.user_id AS user_id,s.id AS id from ((user_scopes us join organizational_unit_closure oc on(oc.ancestor_id = us.organizational_unit_id)) join students s on(s.organizational_unit_id = oc.descendant_id)) where us.scope_type = 'ORG_UNIT';

ALTER TABLE public.admission_subscriptions ALTER COLUMN "consented_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.admission_subscriptions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.admission_subscriptions ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.api_access_logs ALTER COLUMN "requested_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.api_clients ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.approval_actions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.approval_requests ALTER COLUMN "requested_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.audit_logs ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.auth_sessions ALTER COLUMN "last_seen_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.auth_sessions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_offerings ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_offerings ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_outline_versions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_outline_versions ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_registrations ALTER COLUMN "registered_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_registrations ALTER COLUMN "status_changed_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.course_versions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.courses ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.courses ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.curriculum_courses ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.curriculum_groups ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.curriculum_prerequisites ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.education_levels ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.grade_policies ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.grade_revisions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.graduation_events ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.graduation_evidence ALTER COLUMN "verified_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.graduation_policies ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.import_batches ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.import_errors ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.import_rows ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.knowledge_blocks ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.knowledge_blocks ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.majors ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.majors ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.notification_deliveries ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.notifications ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.organizational_units ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.organizational_units ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.password_reset_tokens ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.permissions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_catalog_sources ALTER COLUMN "retrieved_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_learning_outcomes ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_review_documents ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_review_minutes ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_version_sources ALTER COLUMN "retrieved_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_version_tracks ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_versions ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.program_versions ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.public_documents ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.public_documents ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.registration_period_scopes ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.registration_periods ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.registration_periods ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.roles ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.student_class_memberships ALTER COLUMN "joined_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.student_classes ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.student_classes ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.student_course_results ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.student_program_assignments ALTER COLUMN "assigned_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.students ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.students ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.study_tracks ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.system_settings ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.thesis_defenses ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.thesis_defenses ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.thesis_supervisors ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.thesis_topics ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.thesis_topics ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.training_programs ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.training_programs ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.user_roles ALTER COLUMN "assigned_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.user_scopes ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.users ALTER COLUMN "created_at" SET DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.users ALTER COLUMN "updated_at" SET DEFAULT CURRENT_TIMESTAMP;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'academic_terms_pkey' AND conrelid = 'public.academic_terms'::regclass
  ) THEN
    ALTER TABLE public.academic_terms ADD CONSTRAINT academic_terms_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'admission_subscriptions_pkey' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT admission_subscriptions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_access_logs_pkey' AND conrelid = 'public.api_access_logs'::regclass
  ) THEN
    ALTER TABLE public.api_access_logs ADD CONSTRAINT api_access_logs_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_client_scopes_pkey' AND conrelid = 'public.api_client_scopes'::regclass
  ) THEN
    ALTER TABLE public.api_client_scopes ADD CONSTRAINT api_client_scopes_pkey PRIMARY KEY ("api_client_id", "api_scope_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_clients_pkey' AND conrelid = 'public.api_clients'::regclass
  ) THEN
    ALTER TABLE public.api_clients ADD CONSTRAINT api_clients_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_scopes_pkey' AND conrelid = 'public.api_scopes'::regclass
  ) THEN
    ALTER TABLE public.api_scopes ADD CONSTRAINT api_scopes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'approval_actions_pkey' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT approval_actions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'approval_requests_pkey' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT approval_requests_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'audit_logs_pkey' AND conrelid = 'public.audit_logs'::regclass
  ) THEN
    ALTER TABLE public.audit_logs ADD CONSTRAINT audit_logs_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'auth_sessions_pkey' AND conrelid = 'public.auth_sessions'::regclass
  ) THEN
    ALTER TABLE public.auth_sessions ADD CONSTRAINT auth_sessions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_offerings_pkey' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT course_offerings_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_outline_versions_pkey' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT course_outline_versions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_registrations_pkey' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT course_registrations_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_versions_pkey' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT course_versions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'courses_pkey' AND conrelid = 'public.courses'::regclass
  ) THEN
    ALTER TABLE public.courses ADD CONSTRAINT courses_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_course_plos_pkey' AND conrelid = 'public.curriculum_course_plos'::regclass
  ) THEN
    ALTER TABLE public.curriculum_course_plos ADD CONSTRAINT curriculum_course_plos_pkey PRIMARY KEY ("curriculum_course_id", "plo_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_courses_pkey' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT curriculum_courses_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_groups_pkey' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT curriculum_groups_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_prerequisites_pkey' AND conrelid = 'public.curriculum_prerequisites'::regclass
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ADD CONSTRAINT curriculum_prerequisites_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'education_level_tracks_pkey' AND conrelid = 'public.education_level_tracks'::regclass
  ) THEN
    ALTER TABLE public.education_level_tracks ADD CONSTRAINT education_level_tracks_pkey PRIMARY KEY ("education_level_id", "study_track_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'education_levels_pkey' AND conrelid = 'public.education_levels'::regclass
  ) THEN
    ALTER TABLE public.education_levels ADD CONSTRAINT education_levels_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_details_pkey' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT grade_details_pkey PRIMARY KEY ("result_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_policies_pkey' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT grade_policies_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_revisions_pkey' AND conrelid = 'public.grade_revisions'::regclass
  ) THEN
    ALTER TABLE public.grade_revisions ADD CONSTRAINT grade_revisions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'graduation_events_pkey' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT graduation_events_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'graduation_evidence_pkey' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT graduation_evidence_pkey PRIMARY KEY ("assignment_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'graduation_policies_pkey' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT graduation_policies_pkey PRIMARY KEY ("program_version_track_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'import_batches_pkey' AND conrelid = 'public.import_batches'::regclass
  ) THEN
    ALTER TABLE public.import_batches ADD CONSTRAINT import_batches_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'import_errors_pkey' AND conrelid = 'public.import_errors'::regclass
  ) THEN
    ALTER TABLE public.import_errors ADD CONSTRAINT import_errors_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'import_rows_pkey' AND conrelid = 'public.import_rows'::regclass
  ) THEN
    ALTER TABLE public.import_rows ADD CONSTRAINT import_rows_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'knowledge_blocks_pkey' AND conrelid = 'public.knowledge_blocks'::regclass
  ) THEN
    ALTER TABLE public.knowledge_blocks ADD CONSTRAINT knowledge_blocks_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'majors_pkey' AND conrelid = 'public.majors'::regclass
  ) THEN
    ALTER TABLE public.majors ADD CONSTRAINT majors_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'migrations_pkey' AND conrelid = 'public.migrations'::regclass
  ) THEN
    ALTER TABLE public.migrations ADD CONSTRAINT migrations_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'notification_deliveries_pkey' AND conrelid = 'public.notification_deliveries'::regclass
  ) THEN
    ALTER TABLE public.notification_deliveries ADD CONSTRAINT notification_deliveries_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'notifications_pkey' AND conrelid = 'public.notifications'::regclass
  ) THEN
    ALTER TABLE public.notifications ADD CONSTRAINT notifications_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'organizational_unit_closure_pkey' AND conrelid = 'public.organizational_unit_closure'::regclass
  ) THEN
    ALTER TABLE public.organizational_unit_closure ADD CONSTRAINT organizational_unit_closure_pkey PRIMARY KEY ("ancestor_id", "descendant_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'organizational_units_pkey' AND conrelid = 'public.organizational_units'::regclass
  ) THEN
    ALTER TABLE public.organizational_units ADD CONSTRAINT organizational_units_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'password_reset_tokens_pkey' AND conrelid = 'public.password_reset_tokens'::regclass
  ) THEN
    ALTER TABLE public.password_reset_tokens ADD CONSTRAINT password_reset_tokens_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'permissions_pkey' AND conrelid = 'public.permissions'::regclass
  ) THEN
    ALTER TABLE public.permissions ADD CONSTRAINT permissions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_catalog_sources_pkey' AND conrelid = 'public.program_catalog_sources'::regclass
  ) THEN
    ALTER TABLE public.program_catalog_sources ADD CONSTRAINT program_catalog_sources_pkey PRIMARY KEY ("program_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_learning_outcomes_pkey' AND conrelid = 'public.program_learning_outcomes'::regclass
  ) THEN
    ALTER TABLE public.program_learning_outcomes ADD CONSTRAINT program_learning_outcomes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_review_documents_pkey' AND conrelid = 'public.program_review_documents'::regclass
  ) THEN
    ALTER TABLE public.program_review_documents ADD CONSTRAINT program_review_documents_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_review_minutes_pkey' AND conrelid = 'public.program_review_minutes'::regclass
  ) THEN
    ALTER TABLE public.program_review_minutes ADD CONSTRAINT program_review_minutes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_ui_details_pkey' AND conrelid = 'public.program_ui_details'::regclass
  ) THEN
    ALTER TABLE public.program_ui_details ADD CONSTRAINT program_ui_details_pkey PRIMARY KEY ("program_version_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_version_sources_pkey' AND conrelid = 'public.program_version_sources'::regclass
  ) THEN
    ALTER TABLE public.program_version_sources ADD CONSTRAINT program_version_sources_pkey PRIMARY KEY ("program_version_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_version_tracks_pkey' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT program_version_tracks_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_versions_pkey' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT program_versions_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'public_documents_pkey' AND conrelid = 'public.public_documents'::regclass
  ) THEN
    ALTER TABLE public.public_documents ADD CONSTRAINT public_documents_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'registration_period_rules_pkey' AND conrelid = 'public.registration_period_rules'::regclass
  ) THEN
    ALTER TABLE public.registration_period_rules ADD CONSTRAINT registration_period_rules_pkey PRIMARY KEY ("registration_period_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'registration_period_scopes_pkey' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT registration_period_scopes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'registration_periods_pkey' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT registration_periods_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'role_permissions_pkey' AND conrelid = 'public.role_permissions'::regclass
  ) THEN
    ALTER TABLE public.role_permissions ADD CONSTRAINT role_permissions_pkey PRIMARY KEY ("role_id", "permission_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'roles_pkey' AND conrelid = 'public.roles'::regclass
  ) THEN
    ALTER TABLE public.roles ADD CONSTRAINT roles_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_class_memberships_pkey' AND conrelid = 'public.student_class_memberships'::regclass
  ) THEN
    ALTER TABLE public.student_class_memberships ADD CONSTRAINT student_class_memberships_pkey PRIMARY KEY ("student_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_classes_pkey' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT student_classes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_course_results_pkey' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT student_course_results_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_program_assignments_pkey' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT student_program_assignments_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'students_pkey' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT students_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'study_tracks_pkey' AND conrelid = 'public.study_tracks'::regclass
  ) THEN
    ALTER TABLE public.study_tracks ADD CONSTRAINT study_tracks_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'system_settings_pkey' AND conrelid = 'public.system_settings'::regclass
  ) THEN
    ALTER TABLE public.system_settings ADD CONSTRAINT system_settings_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_defense_levels_pkey' AND conrelid = 'public.thesis_defense_levels'::regclass
  ) THEN
    ALTER TABLE public.thesis_defense_levels ADD CONSTRAINT thesis_defense_levels_pkey PRIMARY KEY ("education_level_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_defenses_pkey' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT thesis_defenses_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_supervisors_pkey' AND conrelid = 'public.thesis_supervisors'::regclass
  ) THEN
    ALTER TABLE public.thesis_supervisors ADD CONSTRAINT thesis_supervisors_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_topics_pkey' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT thesis_topics_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'training_programs_pkey' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT training_programs_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'user_roles_pkey' AND conrelid = 'public.user_roles'::regclass
  ) THEN
    ALTER TABLE public.user_roles ADD CONSTRAINT user_roles_pkey PRIMARY KEY ("user_id", "role_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'user_scopes_pkey' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT user_scopes_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'users_pkey' AND conrelid = 'public.users'::regclass
  ) THEN
    ALTER TABLE public.users ADD CONSTRAINT users_pkey PRIMARY KEY ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'workflow_transitions_pkey' AND conrelid = 'public.workflow_transitions'::regclass
  ) THEN
    ALTER TABLE public.workflow_transitions ADD CONSTRAINT workflow_transitions_pkey PRIMARY KEY ("entity_type", "from_status", "to_status");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'academic_terms_uk_academic_terms_year_semester' AND conrelid = 'public.academic_terms'::regclass
  ) THEN
    ALTER TABLE public.academic_terms ADD CONSTRAINT academic_terms_uk_academic_terms_year_semester UNIQUE ("academic_year", "semester");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'admission_subscriptions_fingerprint' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT admission_subscriptions_fingerprint UNIQUE ("fingerprint");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_clients_uk_api_clients_code' AND conrelid = 'public.api_clients'::regclass
  ) THEN
    ALTER TABLE public.api_clients ADD CONSTRAINT api_clients_uk_api_clients_code UNIQUE ("client_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'api_scopes_uk_api_scopes_code' AND conrelid = 'public.api_scopes'::regclass
  ) THEN
    ALTER TABLE public.api_scopes ADD CONSTRAINT api_scopes_uk_api_scopes_code UNIQUE ("scope_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'approval_requests_uk_approval_requests_no' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT approval_requests_uk_approval_requests_no UNIQUE ("request_no");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'approval_requests_uk_approval_requests_pending' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT approval_requests_uk_approval_requests_pending UNIQUE ("pending_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_offerings_uk_course_offerings_period_class' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT course_offerings_uk_course_offerings_period_class UNIQUE ("registration_period_id", "class_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_outline_versions_uk_course_outline_versions' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT course_outline_versions_uk_course_outline_versions UNIQUE ("course_version_id", "outline_version_no");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_outline_versions_uk_course_outline_published' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT course_outline_versions_uk_course_outline_published UNIQUE ("published_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_registrations_uk_course_registrations_student_offering' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT course_registrations_uk_course_registrations_student_offering UNIQUE ("student_id", "course_offering_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_versions_uk_course_versions_course_version' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT course_versions_uk_course_versions_course_version UNIQUE ("course_id", "version_no");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'course_versions_uk_course_versions_active' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT course_versions_uk_course_versions_active UNIQUE ("active_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'courses_uk_courses_course_code' AND conrelid = 'public.courses'::regclass
  ) THEN
    ALTER TABLE public.courses ADD CONSTRAINT courses_uk_courses_course_code UNIQUE ("course_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_courses_uk_curriculum_courses_group_course' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT curriculum_courses_uk_curriculum_courses_group_course UNIQUE ("curriculum_group_id", "course_version_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_courses_uk_curriculum_courses_track_course' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT curriculum_courses_uk_curriculum_courses_track_course UNIQUE ("program_version_track_id", "course_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_groups_uk_curriculum_groups_code' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT curriculum_groups_uk_curriculum_groups_code UNIQUE ("program_version_track_id", "group_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'curriculum_prerequisites_uk_curriculum_prerequisites_pair' AND conrelid = 'public.curriculum_prerequisites'::regclass
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ADD CONSTRAINT curriculum_prerequisites_uk_curriculum_prerequisites_pair UNIQUE ("curriculum_course_id", "prerequisite_curriculum_course_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'education_levels_uk_education_levels_code' AND conrelid = 'public.education_levels'::regclass
  ) THEN
    ALTER TABLE public.education_levels ADD CONSTRAINT education_levels_uk_education_levels_code UNIQUE ("level_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_details_uk_grade_registration' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT grade_details_uk_grade_registration UNIQUE ("registration_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_policies_uk_grade_policy_offering' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT grade_policies_uk_grade_policy_offering UNIQUE ("course_offering_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'grade_revisions_uk_grade_revision' AND conrelid = 'public.grade_revisions'::regclass
  ) THEN
    ALTER TABLE public.grade_revisions ADD CONSTRAINT grade_revisions_uk_grade_revision UNIQUE ("result_id", "revision");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'import_rows_uk_import_rows_batch_row' AND conrelid = 'public.import_rows'::regclass
  ) THEN
    ALTER TABLE public.import_rows ADD CONSTRAINT import_rows_uk_import_rows_batch_row UNIQUE ("import_batch_id", "row_no");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'knowledge_blocks_block_code' AND conrelid = 'public.knowledge_blocks'::regclass
  ) THEN
    ALTER TABLE public.knowledge_blocks ADD CONSTRAINT knowledge_blocks_block_code UNIQUE ("block_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'majors_uk_majors_code' AND conrelid = 'public.majors'::regclass
  ) THEN
    ALTER TABLE public.majors ADD CONSTRAINT majors_uk_majors_code UNIQUE ("major_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'notifications_uk_notifications_dedupe' AND conrelid = 'public.notifications'::regclass
  ) THEN
    ALTER TABLE public.notifications ADD CONSTRAINT notifications_uk_notifications_dedupe UNIQUE ("dedupe_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'organizational_units_uk_organizational_units_code' AND conrelid = 'public.organizational_units'::regclass
  ) THEN
    ALTER TABLE public.organizational_units ADD CONSTRAINT organizational_units_uk_organizational_units_code UNIQUE ("unit_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'password_reset_tokens_uk_password_reset_tokens_hash' AND conrelid = 'public.password_reset_tokens'::regclass
  ) THEN
    ALTER TABLE public.password_reset_tokens ADD CONSTRAINT password_reset_tokens_uk_password_reset_tokens_hash UNIQUE ("token_hash");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'permissions_uk_permissions_code' AND conrelid = 'public.permissions'::regclass
  ) THEN
    ALTER TABLE public.permissions ADD CONSTRAINT permissions_uk_permissions_code UNIQUE ("permission_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_catalog_sources_source_major_id' AND conrelid = 'public.program_catalog_sources'::regclass
  ) THEN
    ALTER TABLE public.program_catalog_sources ADD CONSTRAINT program_catalog_sources_source_major_id UNIQUE ("source_major_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_learning_outcomes_uk_program_learning_outcomes_code' AND conrelid = 'public.program_learning_outcomes'::regclass
  ) THEN
    ALTER TABLE public.program_learning_outcomes ADD CONSTRAINT program_learning_outcomes_uk_program_learning_outcomes_code UNIQUE ("program_version_id", "plo_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_review_documents_storage_key' AND conrelid = 'public.program_review_documents'::regclass
  ) THEN
    ALTER TABLE public.program_review_documents ADD CONSTRAINT program_review_documents_storage_key UNIQUE ("storage_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_review_minutes_approval_request_id' AND conrelid = 'public.program_review_minutes'::regclass
  ) THEN
    ALTER TABLE public.program_review_minutes ADD CONSTRAINT program_review_minutes_approval_request_id UNIQUE ("approval_request_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_version_sources_source_programme_id' AND conrelid = 'public.program_version_sources'::regclass
  ) THEN
    ALTER TABLE public.program_version_sources ADD CONSTRAINT program_version_sources_source_programme_id UNIQUE ("source_programme_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_version_tracks_uk_program_version_tracks_code' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT program_version_tracks_uk_program_version_tracks_code UNIQUE ("program_version_id", "track_code_snapshot");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_versions_uk_program_versions_code' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT program_versions_uk_program_versions_code UNIQUE ("program_id", "version_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'program_versions_uk_program_versions_published' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT program_versions_uk_program_versions_published UNIQUE ("published_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'registration_periods_uk_registration_periods_code' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT registration_periods_uk_registration_periods_code UNIQUE ("period_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'roles_uk_roles_code' AND conrelid = 'public.roles'::regclass
  ) THEN
    ALTER TABLE public.roles ADD CONSTRAINT roles_uk_roles_code UNIQUE ("role_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_classes_class_code' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT student_classes_class_code UNIQUE ("class_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_course_results_uk_student_course_results_offering' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT student_course_results_uk_student_course_results_offering UNIQUE ("student_id", "course_offering_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'student_program_assignments_uk_student_program_assignments_acti' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT student_program_assignments_uk_student_program_assignments_acti UNIQUE ("active_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'students_uk_students_code' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT students_uk_students_code UNIQUE ("student_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'students_uk_students_user' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT students_uk_students_user UNIQUE ("user_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'study_tracks_uk_study_tracks_code' AND conrelid = 'public.study_tracks'::regclass
  ) THEN
    ALTER TABLE public.study_tracks ADD CONSTRAINT study_tracks_uk_study_tracks_code UNIQUE ("track_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'system_settings_uk_system_settings_key' AND conrelid = 'public.system_settings'::regclass
  ) THEN
    ALTER TABLE public.system_settings ADD CONSTRAINT system_settings_uk_system_settings_key UNIQUE ("setting_key");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_defenses_uk_defenses_pending' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT thesis_defenses_uk_defenses_pending UNIQUE ("pending_student_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_defenses_uk_defenses_passed_assignment' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT thesis_defenses_uk_defenses_passed_assignment UNIQUE ("passed_assignment_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_supervisors_uk_supervisor_unit_code' AND conrelid = 'public.thesis_supervisors'::regclass
  ) THEN
    ALTER TABLE public.thesis_supervisors ADD CONSTRAINT thesis_supervisors_uk_supervisor_unit_code UNIQUE ("owning_unit_id", "supervisor_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'thesis_topics_uk_topic_current_assignment' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT thesis_topics_uk_topic_current_assignment UNIQUE ("current_assignment");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'training_programs_uk_training_programs_code' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT training_programs_uk_training_programs_code UNIQUE ("program_code");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'user_scopes_uk_user_scopes_target' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT user_scopes_uk_user_scopes_target UNIQUE ("user_id", "scope_type", "target_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'users_uk_users_username' AND conrelid = 'public.users'::regclass
  ) THEN
    ALTER TABLE public.users ADD CONSTRAINT users_uk_users_username UNIQUE ("username");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'users_uk_users_email' AND conrelid = 'public.users'::regclass
  ) THEN
    ALTER TABLE public.users ADD CONSTRAINT users_uk_users_email UNIQUE ("email");
  END IF;
END; $constraint$;

CREATE INDEX IF NOT EXISTS admission_subscriptions_fk_admission_level ON public.admission_subscriptions ("education_level_id");

CREATE INDEX IF NOT EXISTS admission_subscriptions_fk_admission_major ON public.admission_subscriptions ("major_id");

CREATE INDEX IF NOT EXISTS admission_subscriptions_idx_admission_status ON public.admission_subscriptions ("status", "created_at", "id");

CREATE INDEX IF NOT EXISTS api_access_logs_idx_api_access_logs_client_time ON public.api_access_logs ("api_client_id", "requested_at");

CREATE INDEX IF NOT EXISTS api_access_logs_idx_api_access_logs_requested_at ON public.api_access_logs ("requested_at");

CREATE INDEX IF NOT EXISTS api_client_scopes_idx_api_client_scopes_scope ON public.api_client_scopes ("api_scope_id");

CREATE INDEX IF NOT EXISTS api_clients_fk_api_clients_created_by ON public.api_clients ("created_by");

CREATE INDEX IF NOT EXISTS approval_actions_idx_approval_actions_request_time ON public.approval_actions ("approval_request_id", "created_at");

CREATE INDEX IF NOT EXISTS approval_actions_idx_approval_actions_actor_time ON public.approval_actions ("actor_id", "created_at");

CREATE INDEX IF NOT EXISTS approval_requests_idx_approval_requests_pending ON public.approval_requests ("current_status", "requested_at");

CREATE INDEX IF NOT EXISTS approval_requests_idx_approval_requests_version ON public.approval_requests ("program_version_id", "requested_at");

CREATE INDEX IF NOT EXISTS approval_requests_fk_approval_requests_requested_by ON public.approval_requests ("requested_by");

CREATE INDEX IF NOT EXISTS approval_requests_idx_approval_requests_reminder ON public.approval_requests ("current_status", "next_reminder_at");

CREATE INDEX IF NOT EXISTS approval_requests_fk_approval_requests_reviewing_by ON public.approval_requests ("reviewing_by");

CREATE INDEX IF NOT EXISTS audit_logs_idx_audit_logs_entity_time ON public.audit_logs ("entity_type", "entity_id", "created_at");

CREATE INDEX IF NOT EXISTS audit_logs_idx_audit_logs_actor_time ON public.audit_logs ("actor_id", "created_at");

CREATE INDEX IF NOT EXISTS audit_logs_idx_audit_logs_action_time ON public.audit_logs ("action", "created_at");

CREATE INDEX IF NOT EXISTS audit_logs_idx_audit_logs_scope_time ON public.audit_logs ("scope_unit_id", "created_at");

CREATE INDEX IF NOT EXISTS auth_sessions_idx_auth_sessions_user ON public.auth_sessions ("user_id", "revoked_at");

CREATE INDEX IF NOT EXISTS auth_sessions_idx_auth_sessions_expiry ON public.auth_sessions ("expires_at");

CREATE INDEX IF NOT EXISTS course_offerings_idx_course_offerings_course_period ON public.course_offerings ("course_version_id", "registration_period_id");

CREATE INDEX IF NOT EXISTS course_offerings_idx_course_offerings_status ON public.course_offerings ("status");

CREATE INDEX IF NOT EXISTS course_offerings_fk_course_offerings_created_by ON public.course_offerings ("created_by");

CREATE INDEX IF NOT EXISTS course_outline_versions_idx_course_outline_status ON public.course_outline_versions ("course_version_id", "status");

CREATE INDEX IF NOT EXISTS course_outline_versions_fk_course_outline_created_by ON public.course_outline_versions ("created_by");

CREATE INDEX IF NOT EXISTS course_registrations_idx_course_registrations_student_status ON public.course_registrations ("student_id", "status", "registered_at");

CREATE INDEX IF NOT EXISTS course_registrations_idx_course_registrations_offering_status ON public.course_registrations ("course_offering_id", "status");

CREATE INDEX IF NOT EXISTS course_registrations_fk_course_registrations_registered_by ON public.course_registrations ("registered_by");

CREATE INDEX IF NOT EXISTS course_versions_idx_course_versions_course_effective ON public.course_versions ("course_id", "effective_from");

CREATE INDEX IF NOT EXISTS course_versions_idx_course_versions_status ON public.course_versions ("status");

CREATE INDEX IF NOT EXISTS course_versions_fk_course_versions_created_by ON public.course_versions ("created_by");

CREATE INDEX IF NOT EXISTS courses_idx_courses_owning_unit ON public.courses ("owning_unit_id");

CREATE INDEX IF NOT EXISTS courses_idx_courses_status ON public.courses ("status");

CREATE INDEX IF NOT EXISTS curriculum_course_plos_idx_curriculum_course_plos_plo ON public.curriculum_course_plos ("plo_id");

CREATE INDEX IF NOT EXISTS curriculum_courses_idx_curriculum_courses_group_order ON public.curriculum_courses ("curriculum_group_id", "display_order");

CREATE INDEX IF NOT EXISTS curriculum_courses_idx_curriculum_courses_course_version ON public.curriculum_courses ("course_version_id");

CREATE INDEX IF NOT EXISTS curriculum_courses_idx_curriculum_courses_course ON public.curriculum_courses ("course_id");

CREATE INDEX IF NOT EXISTS curriculum_groups_idx_curriculum_groups_track_order ON public.curriculum_groups ("program_version_track_id", "display_order");

CREATE INDEX IF NOT EXISTS curriculum_groups_idx_curriculum_groups_parent ON public.curriculum_groups ("parent_group_id");

CREATE INDEX IF NOT EXISTS curriculum_prerequisites_idx_curriculum_prerequisites_target ON public.curriculum_prerequisites ("prerequisite_curriculum_course_id");

CREATE INDEX IF NOT EXISTS education_level_tracks_idx_education_level_tracks_track ON public.education_level_tracks ("study_track_id");

CREATE INDEX IF NOT EXISTS grade_details_fk_grade_detail_policy ON public.grade_details ("policy_id");

CREATE INDEX IF NOT EXISTS grade_policies_fk_grade_policy_actor ON public.grade_policies ("updated_by");

CREATE INDEX IF NOT EXISTS grade_revisions_fk_grade_history_actor ON public.grade_revisions ("actor_id");

CREATE INDEX IF NOT EXISTS graduation_events_idx_grad_events_assignment ON public.graduation_events ("assignment_id", "event_type", "id");

CREATE INDEX IF NOT EXISTS graduation_events_idx_grad_events_track ON public.graduation_events ("track_id", "id");

CREATE INDEX IF NOT EXISTS graduation_events_fk_grad_event_actor ON public.graduation_events ("actor_id");

CREATE INDEX IF NOT EXISTS graduation_evidence_fk_grad_evidence_actor ON public.graduation_evidence ("verified_by");

CREATE INDEX IF NOT EXISTS graduation_policies_fk_grad_policy_actor ON public.graduation_policies ("updated_by");

CREATE INDEX IF NOT EXISTS import_batches_idx_import_batches_status_time ON public.import_batches ("status", "created_at");

CREATE INDEX IF NOT EXISTS import_batches_idx_import_batches_sha ON public.import_batches ("file_sha256");

CREATE INDEX IF NOT EXISTS import_batches_idx_import_batches_creator ON public.import_batches ("created_by", "created_at");

CREATE INDEX IF NOT EXISTS import_errors_idx_import_errors_row ON public.import_errors ("import_row_id");

CREATE INDEX IF NOT EXISTS import_rows_idx_import_rows_status ON public.import_rows ("import_batch_id", "row_status");

CREATE INDEX IF NOT EXISTS majors_idx_majors_org_unit ON public.majors ("organizational_unit_id");

CREATE INDEX IF NOT EXISTS notification_deliveries_idx_notification_deliveries_queue ON public.notification_deliveries ("status", "next_attempt_at");

CREATE INDEX IF NOT EXISTS notification_deliveries_idx_notification_deliveries_notificatio ON public.notification_deliveries ("notification_id");

CREATE INDEX IF NOT EXISTS notifications_idx_notifications_receiver_unread ON public.notifications ("receiver_id", "is_read", "created_at");

CREATE INDEX IF NOT EXISTS notifications_fk_notifications_sender ON public.notifications ("sender_id");

CREATE INDEX IF NOT EXISTS organizational_unit_closure_idx_org_unit_closure_descendant ON public.organizational_unit_closure ("descendant_id");

CREATE INDEX IF NOT EXISTS organizational_units_idx_organizational_units_parent ON public.organizational_units ("parent_id");

CREATE INDEX IF NOT EXISTS password_reset_tokens_idx_password_reset_tokens_user_expiry ON public.password_reset_tokens ("user_id", "expires_at");

CREATE INDEX IF NOT EXISTS password_reset_tokens_idx_password_reset_tokens_expires ON public.password_reset_tokens ("expires_at");

CREATE INDEX IF NOT EXISTS program_learning_outcomes_idx_program_learning_outcomes_version ON public.program_learning_outcomes ("program_version_id", "display_order");

CREATE INDEX IF NOT EXISTS program_review_documents_fk_program_documents_version ON public.program_review_documents ("program_version_id");

CREATE INDEX IF NOT EXISTS program_review_documents_fk_program_documents_actor ON public.program_review_documents ("uploaded_by");

CREATE INDEX IF NOT EXISTS program_review_documents_idx_review_documents_request ON public.program_review_documents ("approval_request_id");

CREATE INDEX IF NOT EXISTS program_review_minutes_fk_program_minutes_actor ON public.program_review_minutes ("recorded_by");

CREATE INDEX IF NOT EXISTS program_version_tracks_idx_program_version_tracks_track ON public.program_version_tracks ("study_track_id");

CREATE INDEX IF NOT EXISTS program_version_tracks_idx_program_version_tracks_version ON public.program_version_tracks ("program_version_id");

CREATE INDEX IF NOT EXISTS program_versions_idx_program_versions_program_cohort ON public.program_versions ("program_id", "cohort_year");

CREATE INDEX IF NOT EXISTS program_versions_idx_program_versions_status ON public.program_versions ("status");

CREATE INDEX IF NOT EXISTS program_versions_idx_program_versions_cohort_status ON public.program_versions ("cohort_year", "status");

CREATE INDEX IF NOT EXISTS program_versions_fk_program_versions_created_by ON public.program_versions ("created_by");

CREATE INDEX IF NOT EXISTS program_versions_idx_program_versions_source ON public.program_versions ("source_program_version_id");

CREATE INDEX IF NOT EXISTS public_documents_fk_public_document_actor ON public.public_documents ("updated_by");

CREATE INDEX IF NOT EXISTS public_documents_idx_public_document_list ON public.public_documents ("status", "category", "issued_on", "id");

CREATE INDEX IF NOT EXISTS registration_period_scopes_idx_registration_period_scopes_perio ON public.registration_period_scopes ("registration_period_id");

CREATE INDEX IF NOT EXISTS registration_period_scopes_idx_registration_period_scopes_progr ON public.registration_period_scopes ("program_version_id");

CREATE INDEX IF NOT EXISTS registration_period_scopes_idx_registration_period_scopes_major ON public.registration_period_scopes ("major_id", "education_level_id");

CREATE INDEX IF NOT EXISTS registration_period_scopes_fk_registration_period_scopes_level ON public.registration_period_scopes ("education_level_id");

CREATE INDEX IF NOT EXISTS registration_periods_idx_registration_periods_term ON public.registration_periods ("academic_term_id");

CREATE INDEX IF NOT EXISTS registration_periods_idx_registration_periods_status_time ON public.registration_periods ("status", "open_at", "close_at");

CREATE INDEX IF NOT EXISTS registration_periods_fk_registration_periods_created_by ON public.registration_periods ("created_by");

CREATE INDEX IF NOT EXISTS role_permissions_idx_role_permissions_permission ON public.role_permissions ("permission_id");

CREATE INDEX IF NOT EXISTS student_class_memberships_idx_student_class_members_class ON public.student_class_memberships ("class_id", "student_id");

CREATE INDEX IF NOT EXISTS student_class_memberships_fk_student_class_member_creator ON public.student_class_memberships ("created_by");

CREATE INDEX IF NOT EXISTS student_classes_fk_student_class_track ON public.student_classes ("program_version_track_id");

CREATE INDEX IF NOT EXISTS student_classes_fk_student_class_creator ON public.student_classes ("created_by");

CREATE INDEX IF NOT EXISTS student_course_results_idx_student_course_results_student_cours ON public.student_course_results ("student_id", "course_version_id", "result_status");

CREATE INDEX IF NOT EXISTS student_course_results_fk_student_course_results_course_version ON public.student_course_results ("course_version_id");

CREATE INDEX IF NOT EXISTS student_course_results_fk_student_course_results_offering ON public.student_course_results ("course_offering_id");

CREATE INDEX IF NOT EXISTS student_course_results_fk_student_course_results_recorded_by ON public.student_course_results ("recorded_by");

CREATE INDEX IF NOT EXISTS student_course_results_idx_student_course_results_course ON public.student_course_results ("student_id", "course_id", "result_status");

CREATE INDEX IF NOT EXISTS student_course_results_fk_student_course_results_course ON public.student_course_results ("course_id");

CREATE INDEX IF NOT EXISTS student_program_assignments_idx_student_program_assignments_stu ON public.student_program_assignments ("student_id", "assignment_status", "assigned_at");

CREATE INDEX IF NOT EXISTS student_program_assignments_idx_student_program_assignments_tra ON public.student_program_assignments ("program_version_track_id", "assignment_status");

CREATE INDEX IF NOT EXISTS student_program_assignments_fk_student_program_assignments_assi ON public.student_program_assignments ("assigned_by");

CREATE INDEX IF NOT EXISTS students_idx_students_admission_year ON public.students ("admission_year");

CREATE INDEX IF NOT EXISTS students_idx_students_status ON public.students ("status");

CREATE INDEX IF NOT EXISTS students_idx_students_org_unit ON public.students ("organizational_unit_id");

CREATE INDEX IF NOT EXISTS system_settings_fk_system_settings_updated_by ON public.system_settings ("updated_by");

CREATE INDEX IF NOT EXISTS thesis_defenses_idx_defenses_date ON public.thesis_defenses ("defense_date", "id");

CREATE INDEX IF NOT EXISTS thesis_defenses_idx_defenses_status ON public.thesis_defenses ("status", "defense_date");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_student ON public.thesis_defenses ("student_id");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_assignment ON public.thesis_defenses ("assignment_id");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_track ON public.thesis_defenses ("program_version_track_id");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_creator ON public.thesis_defenses ("created_by");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_grader ON public.thesis_defenses ("graded_by");

CREATE INDEX IF NOT EXISTS thesis_defenses_fk_defenses_canceller ON public.thesis_defenses ("cancelled_by");

CREATE INDEX IF NOT EXISTS thesis_defenses_idx_defense_topic ON public.thesis_defenses ("topic_id");

CREATE INDEX IF NOT EXISTS thesis_supervisors_fk_supervisor_creator ON public.thesis_supervisors ("created_by");

CREATE INDEX IF NOT EXISTS thesis_topics_idx_topics_status ON public.thesis_topics ("status", "id");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_assignment ON public.thesis_topics ("assignment_id");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_supervisor ON public.thesis_topics ("supervisor_id");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_creator ON public.thesis_topics ("created_by");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_reviewer ON public.thesis_topics ("reviewed_by");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_completer ON public.thesis_topics ("completed_by");

CREATE INDEX IF NOT EXISTS thesis_topics_fk_topic_canceller ON public.thesis_topics ("cancelled_by");

CREATE INDEX IF NOT EXISTS training_programs_idx_training_programs_major ON public.training_programs ("major_id");

CREATE INDEX IF NOT EXISTS training_programs_idx_training_programs_level ON public.training_programs ("education_level_id");

CREATE INDEX IF NOT EXISTS training_programs_idx_training_programs_unit ON public.training_programs ("managing_unit_id");

CREATE INDEX IF NOT EXISTS user_roles_idx_user_roles_role ON public.user_roles ("role_id");

CREATE INDEX IF NOT EXISTS user_roles_fk_user_roles_assigned_by ON public.user_roles ("assigned_by");

CREATE INDEX IF NOT EXISTS user_scopes_idx_user_scopes_org_unit ON public.user_scopes ("organizational_unit_id");

CREATE INDEX IF NOT EXISTS user_scopes_idx_user_scopes_major ON public.user_scopes ("major_id");

CREATE INDEX IF NOT EXISTS user_scopes_idx_user_scopes_program ON public.user_scopes ("program_id");

CREATE INDEX IF NOT EXISTS users_idx_users_org_unit ON public.users ("organizational_unit_id");

CREATE INDEX IF NOT EXISTS users_idx_users_status ON public.users ("account_status");

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_admission_level' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT fk_admission_level FOREIGN KEY ("education_level_id") REFERENCES public.education_levels ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_admission_major' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT fk_admission_major FOREIGN KEY ("major_id") REFERENCES public.majors ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_api_access_logs_client' AND conrelid = 'public.api_access_logs'::regclass
  ) THEN
    ALTER TABLE public.api_access_logs ADD CONSTRAINT fk_api_access_logs_client FOREIGN KEY ("api_client_id") REFERENCES public.api_clients ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_api_client_scopes_client' AND conrelid = 'public.api_client_scopes'::regclass
  ) THEN
    ALTER TABLE public.api_client_scopes ADD CONSTRAINT fk_api_client_scopes_client FOREIGN KEY ("api_client_id") REFERENCES public.api_clients ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_api_client_scopes_scope' AND conrelid = 'public.api_client_scopes'::regclass
  ) THEN
    ALTER TABLE public.api_client_scopes ADD CONSTRAINT fk_api_client_scopes_scope FOREIGN KEY ("api_scope_id") REFERENCES public.api_scopes ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_api_clients_created_by' AND conrelid = 'public.api_clients'::regclass
  ) THEN
    ALTER TABLE public.api_clients ADD CONSTRAINT fk_api_clients_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_approval_actions_actor' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT fk_approval_actions_actor FOREIGN KEY ("actor_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_approval_actions_request' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT fk_approval_actions_request FOREIGN KEY ("approval_request_id") REFERENCES public.approval_requests ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_approval_requests_requested_by' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT fk_approval_requests_requested_by FOREIGN KEY ("requested_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_approval_requests_reviewing_by' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT fk_approval_requests_reviewing_by FOREIGN KEY ("reviewing_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_approval_requests_version' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT fk_approval_requests_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_audit_logs_actor' AND conrelid = 'public.audit_logs'::regclass
  ) THEN
    ALTER TABLE public.audit_logs ADD CONSTRAINT fk_audit_logs_actor FOREIGN KEY ("actor_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_audit_logs_scope_unit' AND conrelid = 'public.audit_logs'::regclass
  ) THEN
    ALTER TABLE public.audit_logs ADD CONSTRAINT fk_audit_logs_scope_unit FOREIGN KEY ("scope_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_auth_session_user' AND conrelid = 'public.auth_sessions'::regclass
  ) THEN
    ALTER TABLE public.auth_sessions ADD CONSTRAINT fk_auth_session_user FOREIGN KEY ("user_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_offerings_course_version' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT fk_course_offerings_course_version FOREIGN KEY ("course_version_id") REFERENCES public.course_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_offerings_created_by' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT fk_course_offerings_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_offerings_period' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT fk_course_offerings_period FOREIGN KEY ("registration_period_id") REFERENCES public.registration_periods ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_outline_course_version' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT fk_course_outline_course_version FOREIGN KEY ("course_version_id") REFERENCES public.course_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_outline_created_by' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT fk_course_outline_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_registrations_offering' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT fk_course_registrations_offering FOREIGN KEY ("course_offering_id") REFERENCES public.course_offerings ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_registrations_registered_by' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT fk_course_registrations_registered_by FOREIGN KEY ("registered_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_registrations_student' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT fk_course_registrations_student FOREIGN KEY ("student_id") REFERENCES public.students ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_versions_course' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT fk_course_versions_course FOREIGN KEY ("course_id") REFERENCES public.courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_course_versions_created_by' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT fk_course_versions_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_courses_owning_unit' AND conrelid = 'public.courses'::regclass
  ) THEN
    ALTER TABLE public.courses ADD CONSTRAINT fk_courses_owning_unit FOREIGN KEY ("owning_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_course_plos_course' AND conrelid = 'public.curriculum_course_plos'::regclass
  ) THEN
    ALTER TABLE public.curriculum_course_plos ADD CONSTRAINT fk_curriculum_course_plos_course FOREIGN KEY ("curriculum_course_id") REFERENCES public.curriculum_courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_course_plos_plo' AND conrelid = 'public.curriculum_course_plos'::regclass
  ) THEN
    ALTER TABLE public.curriculum_course_plos ADD CONSTRAINT fk_curriculum_course_plos_plo FOREIGN KEY ("plo_id") REFERENCES public.program_learning_outcomes ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_courses_course' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT fk_curriculum_courses_course FOREIGN KEY ("course_id") REFERENCES public.courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_courses_course_version' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT fk_curriculum_courses_course_version FOREIGN KEY ("course_version_id") REFERENCES public.course_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_courses_group' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT fk_curriculum_courses_group FOREIGN KEY ("curriculum_group_id") REFERENCES public.curriculum_groups ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_courses_track' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT fk_curriculum_courses_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_groups_parent' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT fk_curriculum_groups_parent FOREIGN KEY ("parent_group_id") REFERENCES public.curriculum_groups ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_groups_track' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT fk_curriculum_groups_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_prerequisites_course' AND conrelid = 'public.curriculum_prerequisites'::regclass
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ADD CONSTRAINT fk_curriculum_prerequisites_course FOREIGN KEY ("curriculum_course_id") REFERENCES public.curriculum_courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_curriculum_prerequisites_required_course' AND conrelid = 'public.curriculum_prerequisites'::regclass
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ADD CONSTRAINT fk_curriculum_prerequisites_required_course FOREIGN KEY ("prerequisite_curriculum_course_id") REFERENCES public.curriculum_courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_education_level_tracks_level' AND conrelid = 'public.education_level_tracks'::regclass
  ) THEN
    ALTER TABLE public.education_level_tracks ADD CONSTRAINT fk_education_level_tracks_level FOREIGN KEY ("education_level_id") REFERENCES public.education_levels ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_education_level_tracks_track' AND conrelid = 'public.education_level_tracks'::regclass
  ) THEN
    ALTER TABLE public.education_level_tracks ADD CONSTRAINT fk_education_level_tracks_track FOREIGN KEY ("study_track_id") REFERENCES public.study_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_detail_policy' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT fk_grade_detail_policy FOREIGN KEY ("policy_id") REFERENCES public.grade_policies ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_detail_registration' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT fk_grade_detail_registration FOREIGN KEY ("registration_id") REFERENCES public.course_registrations ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_detail_result' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT fk_grade_detail_result FOREIGN KEY ("result_id") REFERENCES public.student_course_results ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_policy_actor' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT fk_grade_policy_actor FOREIGN KEY ("updated_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_policy_offering' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT fk_grade_policy_offering FOREIGN KEY ("course_offering_id") REFERENCES public.course_offerings ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_history_actor' AND conrelid = 'public.grade_revisions'::regclass
  ) THEN
    ALTER TABLE public.grade_revisions ADD CONSTRAINT fk_grade_history_actor FOREIGN KEY ("actor_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grade_history_result' AND conrelid = 'public.grade_revisions'::regclass
  ) THEN
    ALTER TABLE public.grade_revisions ADD CONSTRAINT fk_grade_history_result FOREIGN KEY ("result_id") REFERENCES public.student_course_results ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_event_actor' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT fk_grad_event_actor FOREIGN KEY ("actor_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_event_assignment' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT fk_grad_event_assignment FOREIGN KEY ("assignment_id") REFERENCES public.student_program_assignments ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_event_track' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT fk_grad_event_track FOREIGN KEY ("track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_evidence_actor' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT fk_grad_evidence_actor FOREIGN KEY ("verified_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_evidence_assignment' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT fk_grad_evidence_assignment FOREIGN KEY ("assignment_id") REFERENCES public.student_program_assignments ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_policy_actor' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT fk_grad_policy_actor FOREIGN KEY ("updated_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_grad_policy_track' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT fk_grad_policy_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_import_batches_created_by' AND conrelid = 'public.import_batches'::regclass
  ) THEN
    ALTER TABLE public.import_batches ADD CONSTRAINT fk_import_batches_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_import_errors_row' AND conrelid = 'public.import_errors'::regclass
  ) THEN
    ALTER TABLE public.import_errors ADD CONSTRAINT fk_import_errors_row FOREIGN KEY ("import_row_id") REFERENCES public.import_rows ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_import_rows_batch' AND conrelid = 'public.import_rows'::regclass
  ) THEN
    ALTER TABLE public.import_rows ADD CONSTRAINT fk_import_rows_batch FOREIGN KEY ("import_batch_id") REFERENCES public.import_batches ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_majors_org_unit' AND conrelid = 'public.majors'::regclass
  ) THEN
    ALTER TABLE public.majors ADD CONSTRAINT fk_majors_org_unit FOREIGN KEY ("organizational_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_notification_deliveries_notification' AND conrelid = 'public.notification_deliveries'::regclass
  ) THEN
    ALTER TABLE public.notification_deliveries ADD CONSTRAINT fk_notification_deliveries_notification FOREIGN KEY ("notification_id") REFERENCES public.notifications ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_notifications_receiver' AND conrelid = 'public.notifications'::regclass
  ) THEN
    ALTER TABLE public.notifications ADD CONSTRAINT fk_notifications_receiver FOREIGN KEY ("receiver_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_notifications_sender' AND conrelid = 'public.notifications'::regclass
  ) THEN
    ALTER TABLE public.notifications ADD CONSTRAINT fk_notifications_sender FOREIGN KEY ("sender_id") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_org_unit_closure_ancestor' AND conrelid = 'public.organizational_unit_closure'::regclass
  ) THEN
    ALTER TABLE public.organizational_unit_closure ADD CONSTRAINT fk_org_unit_closure_ancestor FOREIGN KEY ("ancestor_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_org_unit_closure_descendant' AND conrelid = 'public.organizational_unit_closure'::regclass
  ) THEN
    ALTER TABLE public.organizational_unit_closure ADD CONSTRAINT fk_org_unit_closure_descendant FOREIGN KEY ("descendant_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_organizational_units_parent' AND conrelid = 'public.organizational_units'::regclass
  ) THEN
    ALTER TABLE public.organizational_units ADD CONSTRAINT fk_organizational_units_parent FOREIGN KEY ("parent_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_password_reset_tokens_user' AND conrelid = 'public.password_reset_tokens'::regclass
  ) THEN
    ALTER TABLE public.password_reset_tokens ADD CONSTRAINT fk_password_reset_tokens_user FOREIGN KEY ("user_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_catalog_source_program' AND conrelid = 'public.program_catalog_sources'::regclass
  ) THEN
    ALTER TABLE public.program_catalog_sources ADD CONSTRAINT fk_catalog_source_program FOREIGN KEY ("program_id") REFERENCES public.training_programs ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_learning_outcomes_version' AND conrelid = 'public.program_learning_outcomes'::regclass
  ) THEN
    ALTER TABLE public.program_learning_outcomes ADD CONSTRAINT fk_program_learning_outcomes_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_documents_actor' AND conrelid = 'public.program_review_documents'::regclass
  ) THEN
    ALTER TABLE public.program_review_documents ADD CONSTRAINT fk_program_documents_actor FOREIGN KEY ("uploaded_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_documents_version' AND conrelid = 'public.program_review_documents'::regclass
  ) THEN
    ALTER TABLE public.program_review_documents ADD CONSTRAINT fk_program_documents_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_review_documents_request' AND conrelid = 'public.program_review_documents'::regclass
  ) THEN
    ALTER TABLE public.program_review_documents ADD CONSTRAINT fk_review_documents_request FOREIGN KEY ("approval_request_id") REFERENCES public.approval_requests ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_minutes_actor' AND conrelid = 'public.program_review_minutes'::regclass
  ) THEN
    ALTER TABLE public.program_review_minutes ADD CONSTRAINT fk_program_minutes_actor FOREIGN KEY ("recorded_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_minutes_request' AND conrelid = 'public.program_review_minutes'::regclass
  ) THEN
    ALTER TABLE public.program_review_minutes ADD CONSTRAINT fk_program_minutes_request FOREIGN KEY ("approval_request_id") REFERENCES public.approval_requests ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_ui_version' AND conrelid = 'public.program_ui_details'::regclass
  ) THEN
    ALTER TABLE public.program_ui_details ADD CONSTRAINT fk_program_ui_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_version_source_program' AND conrelid = 'public.program_version_sources'::regclass
  ) THEN
    ALTER TABLE public.program_version_sources ADD CONSTRAINT fk_version_source_program FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_version_tracks_track' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT fk_program_version_tracks_track FOREIGN KEY ("study_track_id") REFERENCES public.study_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_version_tracks_version' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT fk_program_version_tracks_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_versions_created_by' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT fk_program_versions_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_versions_program' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT fk_program_versions_program FOREIGN KEY ("program_id") REFERENCES public.training_programs ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_program_versions_source' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT fk_program_versions_source FOREIGN KEY ("source_program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_public_document_actor' AND conrelid = 'public.public_documents'::regclass
  ) THEN
    ALTER TABLE public.public_documents ADD CONSTRAINT fk_public_document_actor FOREIGN KEY ("updated_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_period_rules_period' AND conrelid = 'public.registration_period_rules'::regclass
  ) THEN
    ALTER TABLE public.registration_period_rules ADD CONSTRAINT fk_registration_period_rules_period FOREIGN KEY ("registration_period_id") REFERENCES public.registration_periods ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_period_scopes_level' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT fk_registration_period_scopes_level FOREIGN KEY ("education_level_id") REFERENCES public.education_levels ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_period_scopes_major' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT fk_registration_period_scopes_major FOREIGN KEY ("major_id") REFERENCES public.majors ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_period_scopes_period' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT fk_registration_period_scopes_period FOREIGN KEY ("registration_period_id") REFERENCES public.registration_periods ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_period_scopes_program_version' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT fk_registration_period_scopes_program_version FOREIGN KEY ("program_version_id") REFERENCES public.program_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_periods_created_by' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT fk_registration_periods_created_by FOREIGN KEY ("created_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_registration_periods_term' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT fk_registration_periods_term FOREIGN KEY ("academic_term_id") REFERENCES public.academic_terms ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_role_permissions_permission' AND conrelid = 'public.role_permissions'::regclass
  ) THEN
    ALTER TABLE public.role_permissions ADD CONSTRAINT fk_role_permissions_permission FOREIGN KEY ("permission_id") REFERENCES public.permissions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_role_permissions_role' AND conrelid = 'public.role_permissions'::regclass
  ) THEN
    ALTER TABLE public.role_permissions ADD CONSTRAINT fk_role_permissions_role FOREIGN KEY ("role_id") REFERENCES public.roles ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_class_member_class' AND conrelid = 'public.student_class_memberships'::regclass
  ) THEN
    ALTER TABLE public.student_class_memberships ADD CONSTRAINT fk_student_class_member_class FOREIGN KEY ("class_id") REFERENCES public.student_classes ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_class_member_creator' AND conrelid = 'public.student_class_memberships'::regclass
  ) THEN
    ALTER TABLE public.student_class_memberships ADD CONSTRAINT fk_student_class_member_creator FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_class_member_student' AND conrelid = 'public.student_class_memberships'::regclass
  ) THEN
    ALTER TABLE public.student_class_memberships ADD CONSTRAINT fk_student_class_member_student FOREIGN KEY ("student_id") REFERENCES public.students ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_class_creator' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT fk_student_class_creator FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_class_track' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT fk_student_class_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_course_results_course' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT fk_student_course_results_course FOREIGN KEY ("course_id") REFERENCES public.courses ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_course_results_course_version' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT fk_student_course_results_course_version FOREIGN KEY ("course_version_id") REFERENCES public.course_versions ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_course_results_offering' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT fk_student_course_results_offering FOREIGN KEY ("course_offering_id") REFERENCES public.course_offerings ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_course_results_recorded_by' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT fk_student_course_results_recorded_by FOREIGN KEY ("recorded_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_course_results_student' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT fk_student_course_results_student FOREIGN KEY ("student_id") REFERENCES public.students ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_program_assignments_assigned_by' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT fk_student_program_assignments_assigned_by FOREIGN KEY ("assigned_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_program_assignments_student' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT fk_student_program_assignments_student FOREIGN KEY ("student_id") REFERENCES public.students ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_student_program_assignments_track' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT fk_student_program_assignments_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_students_org_unit' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT fk_students_org_unit FOREIGN KEY ("organizational_unit_id") REFERENCES public.organizational_units ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_students_user' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT fk_students_user FOREIGN KEY ("user_id") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_system_settings_updated_by' AND conrelid = 'public.system_settings'::regclass
  ) THEN
    ALTER TABLE public.system_settings ADD CONSTRAINT fk_system_settings_updated_by FOREIGN KEY ("updated_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defense_level' AND conrelid = 'public.thesis_defense_levels'::regclass
  ) THEN
    ALTER TABLE public.thesis_defense_levels ADD CONSTRAINT fk_defense_level FOREIGN KEY ("education_level_id") REFERENCES public.education_levels ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defense_topic' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defense_topic FOREIGN KEY ("topic_id") REFERENCES public.thesis_topics ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_assignment' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_assignment FOREIGN KEY ("assignment_id") REFERENCES public.student_program_assignments ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_canceller' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_canceller FOREIGN KEY ("cancelled_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_creator' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_creator FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_grader' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_grader FOREIGN KEY ("graded_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_student' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_student FOREIGN KEY ("student_id") REFERENCES public.students ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_defenses_track' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT fk_defenses_track FOREIGN KEY ("program_version_track_id") REFERENCES public.program_version_tracks ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_supervisor_creator' AND conrelid = 'public.thesis_supervisors'::regclass
  ) THEN
    ALTER TABLE public.thesis_supervisors ADD CONSTRAINT fk_supervisor_creator FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_supervisor_unit' AND conrelid = 'public.thesis_supervisors'::regclass
  ) THEN
    ALTER TABLE public.thesis_supervisors ADD CONSTRAINT fk_supervisor_unit FOREIGN KEY ("owning_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_assignment' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_assignment FOREIGN KEY ("assignment_id") REFERENCES public.student_program_assignments ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_canceller' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_canceller FOREIGN KEY ("cancelled_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_completer' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_completer FOREIGN KEY ("completed_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_creator' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_creator FOREIGN KEY ("created_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_reviewer' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_reviewer FOREIGN KEY ("reviewed_by") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_topic_supervisor' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT fk_topic_supervisor FOREIGN KEY ("supervisor_id") REFERENCES public.thesis_supervisors ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_training_programs_level' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT fk_training_programs_level FOREIGN KEY ("education_level_id") REFERENCES public.education_levels ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_training_programs_major' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT fk_training_programs_major FOREIGN KEY ("major_id") REFERENCES public.majors ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_training_programs_unit' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT fk_training_programs_unit FOREIGN KEY ("managing_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_roles_assigned_by' AND conrelid = 'public.user_roles'::regclass
  ) THEN
    ALTER TABLE public.user_roles ADD CONSTRAINT fk_user_roles_assigned_by FOREIGN KEY ("assigned_by") REFERENCES public.users ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_roles_role' AND conrelid = 'public.user_roles'::regclass
  ) THEN
    ALTER TABLE public.user_roles ADD CONSTRAINT fk_user_roles_role FOREIGN KEY ("role_id") REFERENCES public.roles ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_roles_user' AND conrelid = 'public.user_roles'::regclass
  ) THEN
    ALTER TABLE public.user_roles ADD CONSTRAINT fk_user_roles_user FOREIGN KEY ("user_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_scopes_major' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT fk_user_scopes_major FOREIGN KEY ("major_id") REFERENCES public.majors ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_scopes_org_unit' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT fk_user_scopes_org_unit FOREIGN KEY ("organizational_unit_id") REFERENCES public.organizational_units ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_scopes_program' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT fk_user_scopes_program FOREIGN KEY ("program_id") REFERENCES public.training_programs ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_user_scopes_user' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT fk_user_scopes_user FOREIGN KEY ("user_id") REFERENCES public.users ("id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_users_org_unit' AND conrelid = 'public.users'::regclass
  ) THEN
    ALTER TABLE public.users ADD CONSTRAINT fk_users_org_unit FOREIGN KEY ("organizational_unit_id") REFERENCES public.organizational_units ("id") ON DELETE SET NULL;
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_academic_terms_dates' AND conrelid = 'public.academic_terms'::regclass
  ) THEN
    ALTER TABLE public.academic_terms ADD CONSTRAINT chk_academic_terms_dates CHECK ("end_date" is null or "start_date" is null or "end_date" >= "start_date");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_academic_terms_status' AND conrelid = 'public.academic_terms'::regclass
  ) THEN
    ALTER TABLE public.academic_terms ADD CONSTRAINT chk_academic_terms_status CHECK ("status" in ('ACTIVE','CLOSED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_admission_gender' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT chk_admission_gender CHECK ("gender" is null or "gender" in ('MALE','FEMALE','OTHER'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_admission_status' AND conrelid = 'public.admission_subscriptions'::regclass
  ) THEN
    ALTER TABLE public.admission_subscriptions ADD CONSTRAINT chk_admission_status CHECK ("status" in ('NEW','CONTACTED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_api_access_logs_method' AND conrelid = 'public.api_access_logs'::regclass
  ) THEN
    ALTER TABLE public.api_access_logs ADD CONSTRAINT chk_api_access_logs_method CHECK ("http_method" in ('GET','HEAD','OPTIONS'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_api_clients_status' AND conrelid = 'public.api_clients'::regclass
  ) THEN
    ALTER TABLE public.api_clients ADD CONSTRAINT chk_api_clients_status CHECK ("status" in ('ACTIVE','DISABLED','REVOKED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_api_clients_rate' AND conrelid = 'public.api_clients'::regclass
  ) THEN
    ALTER TABLE public.api_clients ADD CONSTRAINT chk_api_clients_rate CHECK ("rate_limit_per_minute" > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_approval_actions_type' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT chk_approval_actions_type CHECK ("action_type" in ('SUBMIT','START_REVIEW','APPROVE','RETURN','CANCEL'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_approval_actions_to_status' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT chk_approval_actions_to_status CHECK ("to_status" in ('PENDING','APPROVED','RETURNED','CANCELLED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_approval_actions_return_comment' AND conrelid = 'public.approval_actions'::regclass
  ) THEN
    ALTER TABLE public.approval_actions ADD CONSTRAINT chk_approval_actions_return_comment CHECK ("action_type" <> 'RETURN' or "comment_text" is not null and "comment_text" <> '');
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_approval_requests_status' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT chk_approval_requests_status CHECK ("current_status" in ('PENDING','APPROVED','RETURNED','CANCELLED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_approval_requests_completed' AND conrelid = 'public.approval_requests'::regclass
  ) THEN
    ALTER TABLE public.approval_requests ADD CONSTRAINT chk_approval_requests_completed CHECK ("current_status" = 'PENDING' and "completed_at" is null or "current_status" <> 'PENDING' and "completed_at" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_offerings_capacity' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT chk_course_offerings_capacity CHECK ("capacity" > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_offerings_min_capacity' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT chk_course_offerings_min_capacity CHECK ("minimum_capacity" is null or "minimum_capacity" <= "capacity");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_offerings_status' AND conrelid = 'public.course_offerings'::regclass
  ) THEN
    ALTER TABLE public.course_offerings ADD CONSTRAINT chk_course_offerings_status CHECK ("status" in ('PLANNED','OPEN','CLOSED','CONFIRMED','CANCELLED','COMPLETED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_outline_status' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT chk_course_outline_status CHECK ("status" in ('DRAFT','PUBLISHED','RETIRED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_outline_file_size' AND conrelid = 'public.course_outline_versions'::regclass
  ) THEN
    ALTER TABLE public.course_outline_versions ADD CONSTRAINT chk_course_outline_file_size CHECK ("file_size_bytes" is null or "file_size_bytes" <= 10485760);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_registrations_status' AND conrelid = 'public.course_registrations'::regclass
  ) THEN
    ALTER TABLE public.course_registrations ADD CONSTRAINT chk_course_registrations_status CHECK ("status" in ('REGISTERED','CANCELLED','WITHDRAWN','VOIDED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_versions_credits' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT chk_course_versions_credits CHECK ("credits" > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_versions_dates' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT chk_course_versions_dates CHECK ("effective_to" is null or "effective_to" >= "effective_from");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_course_versions_status' AND conrelid = 'public.course_versions'::regclass
  ) THEN
    ALTER TABLE public.course_versions ADD CONSTRAINT chk_course_versions_status CHECK ("status" in ('DRAFT','ACTIVE','RETIRED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_courses_status' AND conrelid = 'public.courses'::regclass
  ) THEN
    ALTER TABLE public.courses ADD CONSTRAINT chk_courses_status CHECK ("status" in ('ACTIVE','INACTIVE','RETIRED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_course_plos_level' AND conrelid = 'public.curriculum_course_plos'::regclass
  ) THEN
    ALTER TABLE public.curriculum_course_plos ADD CONSTRAINT chk_curriculum_course_plos_level CHECK ("contribution_level" is null or "contribution_level" in ('INTRODUCE','REINFORCE','MASTER'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_courses_requirement' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT chk_curriculum_courses_requirement CHECK ("requirement_type" in ('REQUIRED','ELECTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_courses_semester' AND conrelid = 'public.curriculum_courses'::regclass
  ) THEN
    ALTER TABLE public.curriculum_courses ADD CONSTRAINT chk_curriculum_courses_semester CHECK ("suggested_semester" is null or "suggested_semester" between 1 and 12);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_groups_min' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT chk_curriculum_groups_min CHECK ("minimum_credits" >= 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_groups_max' AND conrelid = 'public.curriculum_groups'::regclass
  ) THEN
    ALTER TABLE public.curriculum_groups ADD CONSTRAINT chk_curriculum_groups_max CHECK ("maximum_credits" is null or "maximum_credits" >= "minimum_credits");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_curriculum_prerequisites_not_self' AND conrelid = 'public.curriculum_prerequisites'::regclass
  ) THEN
    ALTER TABLE public.curriculum_prerequisites ADD CONSTRAINT chk_curriculum_prerequisites_not_self CHECK ("curriculum_course_id" <> "prerequisite_curriculum_course_id");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_education_levels_status' AND conrelid = 'public.education_levels'::regclass
  ) THEN
    ALTER TABLE public.education_levels ADD CONSTRAINT chk_education_levels_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_education_levels_credits' AND conrelid = 'public.education_levels'::regclass
  ) THEN
    ALTER TABLE public.education_levels ADD CONSTRAINT chk_education_levels_credits CHECK ("min_total_credits" is null or "max_total_credits" is null or "max_total_credits" >= "min_total_credits");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_education_levels_ratio' AND conrelid = 'public.education_levels'::regclass
  ) THEN
    ALTER TABLE public.education_levels ADD CONSTRAINT chk_education_levels_ratio CHECK (("min_elective_ratio" is null or "min_elective_ratio" >= 0 and "min_elective_ratio" <= 100) and ("max_elective_ratio" is null or "max_elective_ratio" >= 0 and "max_elective_ratio" <= 100) and ("min_elective_ratio" is null or "max_elective_ratio" is null or "max_elective_ratio" >= "min_elective_ratio"));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grade_scores' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT chk_grade_scores CHECK (("attendance_score" is null or "attendance_score" between 0 and 10) and ("midterm_score" is null or "midterm_score" between 0 and 10) and ("exam_score" is null or "exam_score" between 0 and 10) and ("total_score" is null or "total_score" between 0 and 10));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grade_state' AND conrelid = 'public.grade_details'::regclass
  ) THEN
    ALTER TABLE public.grade_details ADD CONSTRAINT chk_grade_state CHECK ("state" in ('DRAFT','FINALIZED','VOIDED') and ("state" = 'FINALIZED' and "total_score" is not null and "finalized_at" is not null or "state" <> 'FINALIZED' and "finalized_at" is null));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grade_weights' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT chk_grade_weights CHECK ("attendance_weight" >= 0 and "midterm_weight" >= 0 and "exam_weight" >= 0 and "attendance_weight" + "midterm_weight" + "exam_weight" = 100);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grade_pass' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT chk_grade_pass CHECK ("passing_score" > 0 and "passing_score" <= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grade_precision' AND conrelid = 'public.grade_policies'::regclass
  ) THEN
    ALTER TABLE public.grade_policies ADD CONSTRAINT chk_grade_precision CHECK ("decimal_places" <= 2 and "rounding" in ('HALF_UP','TRUNCATE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_event_type' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT chk_grad_event_type CHECK ("event_type" in ('POLICY','EVIDENCE','CHECK'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_event_identity' AND conrelid = 'public.graduation_events'::regclass
  ) THEN
    ALTER TABLE public.graduation_events ADD CONSTRAINT chk_grad_event_identity CHECK ("event_type" = 'POLICY' and "assignment_id" is null or "event_type" in ('EVIDENCE','CHECK') and "assignment_id" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_revision' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_revision CHECK ("revision" >= 1 and "policy_revision" >= 1);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_gpa' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_gpa CHECK ("gpa" is null and "gpa_reference" is null or "gpa" is not null and "gpa" >= 0 and "gpa" <= 10 and "gpa_reference" is not null and char_length(trim("gpa_reference")) > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_state' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_state CHECK ("language_state" in ('UNKNOWN','MET','NOT_MET') and "other_state" in ('UNKNOWN','MET','NOT_MET'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_expiry' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_expiry CHECK ("language_no_expiry" in (false,true) and ("language_no_expiry" is false or "language_valid_until" is null));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_language' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_language CHECK ("language_state" = 'UNKNOWN' or "language_reference" is not null and char_length(trim("language_reference")) > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_met' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_met CHECK ("language_state" <> 'MET' or "language_no_expiry" is true or "language_valid_until" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_evidence_other' AND conrelid = 'public.graduation_evidence'::regclass
  ) THEN
    ALTER TABLE public.graduation_evidence ADD CONSTRAINT chk_grad_evidence_other CHECK ("other_state" = 'UNKNOWN' or "other_reference" is not null and char_length(trim("other_reference")) > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_policy_revision' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT chk_grad_policy_revision CHECK ("revision" >= 1);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_policy_flags' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT chk_grad_policy_flags CHECK ("require_gpa" in (false,true) and "require_language" in (false,true) and "require_defense" in (false,true));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_policy_gpa' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT chk_grad_policy_gpa CHECK ("require_gpa" is true and "minimum_gpa" is not null and "minimum_gpa" > 0 and "minimum_gpa" <= 10 or "require_gpa" is false and "minimum_gpa" is null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_policy_language' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT chk_grad_policy_language CHECK ("require_language" is false or "language_rule" is not null and char_length(trim("language_rule")) > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_grad_policy_reference' AND conrelid = 'public.graduation_policies'::regclass
  ) THEN
    ALTER TABLE public.graduation_policies ADD CONSTRAINT chk_grad_policy_reference CHECK (char_length(trim("reference")) > 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_import_batches_status' AND conrelid = 'public.import_batches'::regclass
  ) THEN
    ALTER TABLE public.import_batches ADD CONSTRAINT chk_import_batches_status CHECK ("status" in ('UPLOADED','PARSED','VALIDATED','CONFIRMED','COMMITTED','FAILED','CANCELLED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_import_batches_type' AND conrelid = 'public.import_batches'::regclass
  ) THEN
    ALTER TABLE public.import_batches ADD CONSTRAINT chk_import_batches_type CHECK ("import_type" in ('COURSE','STUDENT','STUDENT_RESULT'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_import_rows_status' AND conrelid = 'public.import_rows'::regclass
  ) THEN
    ALTER TABLE public.import_rows ADD CONSTRAINT chk_import_rows_status CHECK ("row_status" in ('PENDING','VALID','INVALID','IMPORTED','SKIPPED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_knowledge_blocks_status' AND conrelid = 'public.knowledge_blocks'::regclass
  ) THEN
    ALTER TABLE public.knowledge_blocks ADD CONSTRAINT chk_knowledge_blocks_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_majors_status' AND conrelid = 'public.majors'::regclass
  ) THEN
    ALTER TABLE public.majors ADD CONSTRAINT chk_majors_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_notification_deliveries_channel' AND conrelid = 'public.notification_deliveries'::regclass
  ) THEN
    ALTER TABLE public.notification_deliveries ADD CONSTRAINT chk_notification_deliveries_channel CHECK ("channel" = 'EMAIL');
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_notification_deliveries_status' AND conrelid = 'public.notification_deliveries'::regclass
  ) THEN
    ALTER TABLE public.notification_deliveries ADD CONSTRAINT chk_notification_deliveries_status CHECK ("status" in ('PENDING','SENT','FAILED','CANCELLED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_notification_deliveries_attempts' AND conrelid = 'public.notification_deliveries'::regclass
  ) THEN
    ALTER TABLE public.notification_deliveries ADD CONSTRAINT chk_notification_deliveries_attempts CHECK ("attempt_count" <= 3);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_notifications_read_state' AND conrelid = 'public.notifications'::regclass
  ) THEN
    ALTER TABLE public.notifications ADD CONSTRAINT chk_notifications_read_state CHECK ("is_read" is false and "read_at" is null or "is_read" is true);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_organizational_units_type' AND conrelid = 'public.organizational_units'::regclass
  ) THEN
    ALTER TABLE public.organizational_units ADD CONSTRAINT chk_organizational_units_type CHECK ("unit_type" in ('FACULTY','DEPARTMENT','CENTER','SCHOOL','OTHER'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_organizational_units_status' AND conrelid = 'public.organizational_units'::regclass
  ) THEN
    ALTER TABLE public.organizational_units ADD CONSTRAINT chk_organizational_units_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_learning_outcomes_status' AND conrelid = 'public.program_learning_outcomes'::regclass
  ) THEN
    ALTER TABLE public.program_learning_outcomes ADD CONSTRAINT chk_program_learning_outcomes_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_version_tracks_credits' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT chk_program_version_tracks_credits CHECK ("required_total_credits" >= 0);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_version_tracks_status' AND conrelid = 'public.program_version_tracks'::regclass
  ) THEN
    ALTER TABLE public.program_version_tracks ADD CONSTRAINT chk_program_version_tracks_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_cohort' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_cohort CHECK ("cohort_year" between 1900 and 2200);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_dates' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_dates CHECK ("effective_to" is null or "effective_from" is null or "effective_to" >= "effective_from");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_status' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_status CHECK ("status" in ('DRAFT','SUBMITTED','REVIEWING','RETURNED','PUBLISHED','ARCHIVED','RETIRED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_lock' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_lock CHECK ("status" not in ('PUBLISHED','ARCHIVED') or "locked_at" is not null and "published_at" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_archived' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_archived CHECK ("status" <> 'ARCHIVED' or "archived_at" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_retired' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_retired CHECK ("status" <> 'RETIRED' or "retired_at" is not null and "status_reason" is not null and "status_reason" <> '');
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_program_versions_submitted' AND conrelid = 'public.program_versions'::regclass
  ) THEN
    ALTER TABLE public.program_versions ADD CONSTRAINT chk_program_versions_submitted CHECK ("status" in ('DRAFT','RETIRED') or "submitted_at" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_public_document_category' AND conrelid = 'public.public_documents'::regclass
  ) THEN
    ALTER TABLE public.public_documents ADD CONSTRAINT chk_public_document_category CHECK ("category" in ('REGULATION','ADMISSION','GUIDE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_public_document_status' AND conrelid = 'public.public_documents'::regclass
  ) THEN
    ALTER TABLE public.public_documents ADD CONSTRAINT chk_public_document_status CHECK ("status" in ('DRAFT','PUBLISHED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_public_document_revision' AND conrelid = 'public.public_documents'::regclass
  ) THEN
    ALTER TABLE public.public_documents ADD CONSTRAINT chk_public_document_revision CHECK ("revision" >= 1);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_registration_period_rules_credits' AND conrelid = 'public.registration_period_rules'::regclass
  ) THEN
    ALTER TABLE public.registration_period_rules ADD CONSTRAINT chk_registration_period_rules_credits CHECK ("minimum_credits" is null or "maximum_credits" is null or "maximum_credits" >= "minimum_credits");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_registration_period_scopes_not_empty' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT chk_registration_period_scopes_not_empty CHECK ("education_level_id" is not null or "major_id" is not null or "cohort_year" is not null or "program_version_id" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_registration_period_scopes_cohort' AND conrelid = 'public.registration_period_scopes'::regclass
  ) THEN
    ALTER TABLE public.registration_period_scopes ADD CONSTRAINT chk_registration_period_scopes_cohort CHECK ("cohort_year" is null or "cohort_year" between 1900 and 2200);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_registration_periods_time' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT chk_registration_periods_time CHECK ("close_at" > "open_at");
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_registration_periods_status' AND conrelid = 'public.registration_periods'::regclass
  ) THEN
    ALTER TABLE public.registration_periods ADD CONSTRAINT chk_registration_periods_status CHECK ("status" in ('SCHEDULED','OPEN','CLOSED','FINALIZED','CANCELLED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_roles_status' AND conrelid = 'public.roles'::regclass
  ) THEN
    ALTER TABLE public.roles ADD CONSTRAINT chk_roles_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_class_year' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT chk_student_class_year CHECK ("admission_year" between 1900 and 2200);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_class_status' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT chk_student_class_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_class_revision' AND conrelid = 'public.student_classes'::regclass
  ) THEN
    ALTER TABLE public.student_classes ADD CONSTRAINT chk_student_class_revision CHECK ("revision" >= 1);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_course_results_status' AND conrelid = 'public.student_course_results'::regclass
  ) THEN
    ALTER TABLE public.student_course_results ADD CONSTRAINT chk_student_course_results_status CHECK ("result_status" in ('PASSED','FAILED','INCOMPLETE','EXEMPTED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_program_assignments_status' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT chk_student_program_assignments_status CHECK ("assignment_status" in ('ACTIVE','ENDED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_student_program_assignments_dates' AND conrelid = 'public.student_program_assignments'::regclass
  ) THEN
    ALTER TABLE public.student_program_assignments ADD CONSTRAINT chk_student_program_assignments_dates CHECK ("assignment_status" = 'ACTIVE' and "ended_at" is null or "assignment_status" = 'ENDED' and "ended_at" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_students_admission_year' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT chk_students_admission_year CHECK ("admission_year" between 1900 and 2200);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_students_status' AND conrelid = 'public.students'::regclass
  ) THEN
    ALTER TABLE public.students ADD CONSTRAINT chk_students_status CHECK ("status" in ('ACTIVE','SUSPENDED','GRADUATED','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_study_tracks_status' AND conrelid = 'public.study_tracks'::regclass
  ) THEN
    ALTER TABLE public.study_tracks ADD CONSTRAINT chk_study_tracks_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_system_settings_type' AND conrelid = 'public.system_settings'::regclass
  ) THEN
    ALTER TABLE public.system_settings ADD CONSTRAINT chk_system_settings_type CHECK ("value_type" in ('STRING','INTEGER','DECIMAL','BOOLEAN','DURATION'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_defenses_threshold' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT chk_defenses_threshold CHECK ("passing_score" > 0 and "passing_score" <= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_defenses_eligibility' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT chk_defenses_eligibility CHECK (char_length(trim("eligibility_note")) >= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_defenses_result' AND conrelid = 'public.thesis_defenses'::regclass
  ) THEN
    ALTER TABLE public.thesis_defenses ADD CONSTRAINT chk_defenses_result CHECK ("status" = 'CHO_BAO_VE' and "average_score" is null and "graded_by" is null and "graded_at" is null and "cancelled_by" is null and "cancelled_at" is null and "cancellation_reason" is null or "status" = 'DA_DAT' and "average_score" is not null and "average_score" >= "passing_score" and "average_score" <= 10 and "graded_by" is not null and "graded_at" is not null and "cancelled_by" is null and "cancelled_at" is null and "cancellation_reason" is null or "status" = 'CHUA_DAT' and "average_score" is not null and "average_score" >= 0 and "average_score" < "passing_score" and "graded_by" is not null and "graded_at" is not null and "cancelled_by" is null and "cancelled_at" is null and "cancellation_reason" is null or "status" = 'DA_HUY' and "average_score" is null and "graded_by" is null and "graded_at" is null and "cancelled_by" is not null and "cancelled_at" is not null and char_length(trim("cancellation_reason")) >= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_supervisor_status' AND conrelid = 'public.thesis_supervisors'::regclass
  ) THEN
    ALTER TABLE public.thesis_supervisors ADD CONSTRAINT chk_supervisor_status CHECK ("status" in ('ACTIVE','INACTIVE'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_topic_status' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT chk_topic_status CHECK ("status" in ('CHO_DUYET','DANG_THUC_HIEN','TU_CHOI','HOAN_THANH','DA_HUY'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_topic_review' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT chk_topic_review CHECK ("status" not in ('DANG_THUC_HIEN','HOAN_THANH','TU_CHOI') or "reviewed_by" is not null and "reviewed_at" is not null and "reviewed_by" <> "created_by" and char_length(trim("review_note")) >= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_topic_completion' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT chk_topic_completion CHECK ("status" <> 'HOAN_THANH' or "completed_by" is not null and "completed_at" is not null and char_length(trim("completion_reference")) > 0 and char_length(trim("completion_note")) >= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_topic_cancel' AND conrelid = 'public.thesis_topics'::regclass
  ) THEN
    ALTER TABLE public.thesis_topics ADD CONSTRAINT chk_topic_cancel CHECK ("status" <> 'DA_HUY' or "cancelled_by" is not null and "cancelled_at" is not null and char_length(trim("cancellation_reason")) >= 10);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_training_programs_status' AND conrelid = 'public.training_programs'::regclass
  ) THEN
    ALTER TABLE public.training_programs ADD CONSTRAINT chk_training_programs_status CHECK ("status" in ('ACTIVE','INACTIVE','RETIRED'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_user_scopes_type' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT chk_user_scopes_type CHECK ("scope_type" in ('GLOBAL','ORG_UNIT','MAJOR','PROGRAM'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_user_scopes_target' AND conrelid = 'public.user_scopes'::regclass
  ) THEN
    ALTER TABLE public.user_scopes ADD CONSTRAINT chk_user_scopes_target CHECK ("scope_type" = 'GLOBAL' and "organizational_unit_id" is null and "major_id" is null and "program_id" is null or "scope_type" = 'ORG_UNIT' and "organizational_unit_id" is not null and "major_id" is null and "program_id" is null or "scope_type" = 'MAJOR' and "organizational_unit_id" is null and "major_id" is not null and "program_id" is null or "scope_type" = 'PROGRAM' and "organizational_unit_id" is null and "major_id" is null and "program_id" is not null);
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_users_status' AND conrelid = 'public.users'::regclass
  ) THEN
    ALTER TABLE public.users ADD CONSTRAINT chk_users_status CHECK ("account_status" in ('ACTIVE','LOCKED','DISABLED','PENDING'));
  END IF;
END; $constraint$;

DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'chk_workflow_transitions_entity' AND conrelid = 'public.workflow_transitions'::regclass
  ) THEN
    ALTER TABLE public.workflow_transitions ADD CONSTRAINT chk_workflow_transitions_entity CHECK ("entity_type" in ('PROGRAM_VERSION','APPROVAL_REQUEST'));
  END IF;
END; $constraint$;

-- Supabase Data API roles must not read application tables directly.

ALTER TABLE public.academic_terms ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.admission_subscriptions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.api_access_logs ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.api_client_scopes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.api_clients ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.api_scopes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.approval_actions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.approval_requests ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.auth_sessions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.course_offerings ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.course_outline_versions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.course_registrations ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.course_versions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.curriculum_course_plos ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.curriculum_courses ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.curriculum_groups ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.curriculum_prerequisites ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.education_level_tracks ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.education_levels ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.grade_details ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.grade_policies ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.grade_revisions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.graduation_events ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.graduation_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.graduation_policies ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.import_batches ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.import_errors ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.import_rows ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.knowledge_blocks ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.majors ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.migrations ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.notification_deliveries ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.organizational_unit_closure ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.organizational_units ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.password_reset_tokens ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_catalog_sources ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_learning_outcomes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_review_documents ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_review_minutes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_ui_details ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_version_sources ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_version_tracks ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.program_versions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.public_documents ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.registration_period_rules ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.registration_period_scopes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.registration_periods ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.student_class_memberships ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.student_classes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.student_course_results ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.student_program_assignments ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.study_tracks ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.system_settings ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thesis_defense_levels ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thesis_defenses ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thesis_supervisors ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thesis_topics ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.training_programs ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_scopes ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.workflow_transitions ENABLE ROW LEVEL SECURITY;
