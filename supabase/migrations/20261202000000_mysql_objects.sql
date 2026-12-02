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
