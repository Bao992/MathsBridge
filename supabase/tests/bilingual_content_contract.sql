begin;
do $$
declare
  v_lesson uuid;
  v_topic uuid;
  v_before text;
  v_after text;
  v_blocked boolean := false;
begin
  select id,topic_id into v_lesson,v_topic from public.lessons order by id limit 1;
  if v_lesson is null then raise exception 'Bilingual content contract test requires a seeded lesson'; end if;
  v_before := private.mb_lesson_content_sha256(v_lesson);
  update public.lessons set worked_example_sepedi='TEMPORARY FINGERPRINT TEST' where id=v_lesson;
  v_after := private.mb_lesson_content_sha256(v_lesson);
  if v_before = v_after then raise exception 'Bilingual fingerprint did not change after Sepedi edit'; end if;

  begin
    update public.topics set status='Published' where id=v_topic;
  exception when others then
    if position('Bilingual Sepedi content is incomplete' in sqlerrm) > 0 then
      v_blocked := true;
    else
      raise;
    end if;
  end;
  if not v_blocked then raise exception 'Publication trigger did not reject missing Sepedi content'; end if;
end $$;
rollback;
