p = jsondecode(fileread('../01_config/parameters.json')).cad_mm;
keys = {'a','z0','R_m','h_m','Rc_in','Rc_out','h_c'};
fid = fopen('../01_config/cad_equations.txt','w');
for k = 1:numel(keys)
    assert(isfield(p,keys{k}), 'Missing key: %s', keys{k});
    fprintf(fid, '"%s"=%.6g\n', keys{k}, p.(keys{k}));
end
fclose(fid);