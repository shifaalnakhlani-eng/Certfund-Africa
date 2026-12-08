-- Fictional catalog entry for an isolated demonstration database.
insert into public.projects(id,name,date,description,image,status)
values ('8505d9ad-4a5d-4e6b-afed-bb88624492e1','Demo certification project','2026',
 'Fictional project used to verify the catalog and application workflows.','/carousel-1.jpg','active')
on conflict (id) do nothing;
