-- منصة النقيب: قاعدة بيانات Supabase
-- الصق الملف كله في: Supabase > SQL Editor > New query > Run
-- (ينفع تشغّله أكتر من مرة. بيضيف الناقص بس، ومابيمسحش أي بيانات موجودة)

-- ───────── الجداول ─────────
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade
);
-- لو الجدول موجود عندك من قبل، السطور دي بتضيف الأعمدة الناقصة بس
alter table public.profiles add column if not exists name text not null default '';
alter table public.profiles add column if not exists grade text not null default 'الثالث الإعدادي';
alter table public.profiles add column if not exists phone text not null default '';
alter table public.profiles add column if not exists governorate text not null default '';
alter table public.profiles add column if not exists address text not null default '';
alter table public.profiles add column if not exists xp int not null default 0;
alter table public.profiles add column if not exists results jsonb not null default '[]'::jsonb;
alter table public.profiles add column if not exists created_at timestamptz not null default now();
alter table public.profiles add column if not exists updated_at timestamptz not null default now();

create table if not exists public.units (
  id uuid primary key default gen_random_uuid(),
  grade text not null,
  title text not null,
  position int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references public.units(id) on delete cascade,
  title text not null,
  video_id text not null default '',          -- معرّف فيديو يوتيوب (11 حرف)
  summary text not null default '',
  quiz jsonb not null default '[]'::jsonb,    -- [{q, o:[...], a: رقم الإجابة الصحيحة}]
  game jsonb,                                 -- {type: match|order, items: [...]}
  position int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.lesson_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  watched boolean not null default false,
  watched_at timestamptz,
  done boolean not null default false,
  done_at timestamptz,
  created_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);

create table if not exists public.quiz_results (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete set null,
  title text not null,
  score int not null,
  total int not null,
  created_at timestamptz not null default now()
);

-- المستر: جدول بيحتوي على مستخدمين بس (مفيش أي سياسة عليه = التطبيق مايقدرش يقرأه ولا يعدّله)
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

-- ───────── دالة تحدد هل المستخدم الحالي هو المستر ─────────
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admins a where a.user_id = auth.uid());
$$;
grant execute on function public.is_admin() to anon, authenticated;

-- ───────── إنشاء بروفايل تلقائي عند التسجيل ─────────
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name, grade, phone, governorate, address)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', ''),
    coalesce(new.raw_user_meta_data ->> 'grade', 'الثالث الإعدادي'),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    coalesce(new.raw_user_meta_data ->> 'governorate', ''),
    coalesce(new.raw_user_meta_data ->> 'address', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ───────── الصلاحيات (RLS): كل حاجة للمستر فقط ─────────
alter table public.profiles enable row level security;
alter table public.units enable row level security;
alter table public.lessons enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.quiz_results enable row level security;
alter table public.admins enable row level security;

-- المحتوى: أي حد يقدر يتفرج، المستر بس هو اللي يضيف ويعدّل ويحذف
drop policy if exists "units read" on public.units;
drop policy if exists "units admin write" on public.units;
create policy "units read" on public.units for select using (true);
create policy "units admin write" on public.units for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "lessons read" on public.lessons;
drop policy if exists "lessons admin write" on public.lessons;
create policy "lessons read" on public.lessons for select using (true);
create policy "lessons admin write" on public.lessons for all using (public.is_admin()) with check (public.is_admin());

-- البروفايل: الطالب يشوف ويعدّل بياناته هو بس، والمستر يشوف الكل
drop policy if exists "profiles read" on public.profiles;
drop policy if exists "profiles update own" on public.profiles;
drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own" on public.profiles for insert with check (id = auth.uid());
create policy "profiles read" on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy "profiles update own" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());

-- التقدّم: الطالب يسجّل تقدّمه هو بس، والمستر يشوف الكل
drop policy if exists "progress read" on public.lesson_progress;
drop policy if exists "progress insert own" on public.lesson_progress;
drop policy if exists "progress update own" on public.lesson_progress;
create policy "progress read" on public.lesson_progress for select using (user_id = auth.uid() or public.is_admin());
create policy "progress insert own" on public.lesson_progress for insert with check (user_id = auth.uid());
create policy "progress update own" on public.lesson_progress for update using (user_id = auth.uid()) with check (user_id = auth.uid());

-- نتايج الاختبارات
drop policy if exists "results read" on public.quiz_results;
drop policy if exists "results insert own" on public.quiz_results;
create policy "results read" on public.quiz_results for select using (user_id = auth.uid() or public.is_admin());
create policy "results insert own" on public.quiz_results for insert with check (user_id = auth.uid());

-- ───────── صلاحيات الوصول للجداول (الحماية الفعلية من سياسات RLS فوق) ─────────
grant usage on schema public to anon, authenticated;
grant select on public.units, public.lessons to anon, authenticated;
grant insert, update, delete on public.units, public.lessons to authenticated;
grant select, insert, update on public.profiles, public.lesson_progress to authenticated;
grant select, insert on public.quiz_results to authenticated;
revoke all on public.admins from anon, authenticated;

-- ───────── دروسك الأساسية (بتتضاف مرة واحدة بس لو مفيش أي وحدات) ─────────
do $$
declare u uuid;
begin
  if not exists (select 1 from public.units) then
    insert into public.units (grade, title, position) values ('الثالث الإعدادي', 'النحو', 0) returning id into u;
    insert into public.lessons (unit_id, title, summary, quiz, game, position) values
      (u, 'مقدمة الوحدة', 'تمهيد للوحدة وأهدافها. أضف ملخص الدرس هنا.', '[]'::jsonb, null::jsonb, 0),
      (u, 'الفاعل', 'الفاعل اسم مرفوع يأتي بعد فعل مبني للمعلوم، ويدل على من قام بالفعل أو اتصف به، مثل: حضرَ الطالبُ. وعلامات رفعه: الضمة في المفرد وجمع التكسير وجمع المؤنث السالم، والألف في المثنى، والواو في جمع المذكر السالم.',
        '[{"q": "ما إعراب كلمة (محمدٌ) في جملة: حضرَ محمدٌ؟", "o": ["فاعل مرفوع", "مفعول به منصوب", "مبتدأ مرفوع", "نائب فاعل"], "a": 0}, {"q": "الفاعل اسم مرفوع يأتي بعد فعل …", "o": ["مبني للمعلوم", "مبني للمجهول", "حرف جر", "حرف عطف"], "a": 0}, {"q": "أي الجمل التالية تحتوي على فاعل؟", "o": ["نجحَ الطالبُ", "الطالبُ مجتهدٌ", "إنَّ العلمَ نورٌ", "في الدار رجلٌ"], "a": 0}, {"q": "ما علامة رفع الفاعل في: جاءَ المعلمونَ؟", "o": ["الواو لأنه جمع مذكر سالم", "الضمة الظاهرة", "الألف لأنه مثنى", "الياء لأنه جمع"], "a": 0}, {"q": "ما الفاعل في جملة: كتبَ الطالبُ الدرسَ؟", "o": ["الطالبُ", "الدرسَ", "كتبَ", "لا يوجد فاعل"], "a": 0}]'::jsonb,
        '{"type": "match", "items": ["حضرَ الطالبُ = الطالبُ فاعل مرفوع", "كتبَ الطالبُ الدرسَ = الدرسَ مفعول به منصوب", "الطالبُ مجتهدٌ = الطالبُ مبتدأ مرفوع"]}'::jsonb, 1),
      (u, 'نائب الفاعل', 'سيُضاف ملخص الدرس هنا.', '[]'::jsonb, null::jsonb, 2),
      (u, 'المبتدأ والخبر', 'سيُضاف ملخص الدرس هنا.', '[]'::jsonb, null::jsonb, 3);
  end if;
end $$;

-- ───────── تعيين المستر (نفّذه مرة واحدة بعد ما المستر يسجّل حساب من الموقع) ─────────
-- غيّر الإيميل واشغّل السطرين دول لوحدهم:
--
-- insert into public.admins (user_id)
-- select id from auth.users where lower(email) = lower('ضع-ايميل-المستر-هنا@example.com')
-- on conflict do nothing;

-- ───────── للتأكد من الخصوصية ─────────
-- شغّل السطر ده لوحده. لو لقيت على profiles سياسة قراءة قديمة (غير "profiles read")
-- بتسمح لأي حد يقرأ، امسحها، عشان أرقام وعناوين الطلاب ماتبقاش مكشوفة.
-- select policyname, cmd, qual from pg_policies where tablename = 'profiles';
