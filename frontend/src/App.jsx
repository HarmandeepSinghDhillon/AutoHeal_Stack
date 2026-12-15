import { useEffect, useState } from 'react';
import './App.css';

export default function App() {
  const [telemetry, setTelemetry] = useState(null);
  const [serviceName, setServiceName] = useState('');
  const [controllerName, setControllerName] = useState('Puppet');
  const [error, setError] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  const fetchHealth = async () => {
    try {
      const res = await fetch('/api/health');
      if (!res.ok) throw new Error('Backend unreachable');
      const data = await res.json();
      setTelemetry(data);
      setError('');
    } catch (err) {
      setError('Spring Boot API offline — awaiting Puppet self-healing...');
    }
  };

  useEffect(() => {
    fetchHealth();
    const timer = setInterval(fetchHealth, 10000);
    return () => clearInterval(timer);
  }, []);

  const handleAdd = async (e) => {
    e.preventDefault();
    if (!serviceName.trim()) return;
    setIsSubmitting(true);
    try {
      await fetch('/api/deployments', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          service: serviceName.trim(),
          managedBy: controllerName
        })
      });
      setServiceName('');
      await fetchHealth();
    } catch (err) {
      setError('Failed to register service — API unavailable');
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="dashboard">
      <header className="hero">
        <div className="hero-top">
          <span className="badge">AWS FREE TIER • SELF-HEALING STACK</span>
          <span className="badge-secondary">INT333 DEVOPS CA3</span>
        </div>
        <h1>Cloud Infrastructure &amp; App Monitor</h1>
        <p>Continuous State Remediation via Terraform, Ansible, Puppet &amp; Nagios</p>
      </header>

      {error && (
        <div className="alert-banner">
          <span className="alert-icon">⚠️</span>
          <div>
            <strong>CRITICAL FAILURE DETECTED:</strong> {error}
          </div>
        </div>
      )}

      {telemetry && (
        <main className="grid">
          <section className="card">
            <div className="card-header">
              <h3>Node Telemetry</h3>
              <span className="live-dot" title="Live Polling"></span>
            </div>
            <div className="telemetry-item">
              <span className="label">Cluster Status:</span>
              <span className="pill-ok">{telemetry.status}</span>
            </div>
            <div className="telemetry-item">
              <span className="label">Instance Hostname:</span>
              <code>{telemetry.hostname}</code>
            </div>
            <div className="telemetry-item">
              <span className="label">Last Synchronization:</span>
              <span>{new Date(telemetry.timestamp).toLocaleTimeString()}</span>
            </div>
            <div className="telemetry-item">
              <span className="label">Enforcement Mode:</span>
              <span className="pill-info">Puppet Pull (30m / On-Demand)</span>
            </div>
          </section>

          <section className="card">
            <div className="card-header">
              <h3>Register Managed Service</h3>
            </div>
            <p className="card-desc">Add a service to track under the continuous drift management pipeline:</p>
            <form onSubmit={handleAdd} className="form-column">
              <input
                value={serviceName}
                onChange={(e) => setServiceName(e.target.value)}
                placeholder="e.g. Redis Cache Worker"
                required
              />
              <div className="form-row">
                <select
                  value={controllerName}
                  onChange={(e) => setControllerName(e.target.value)}
                  className="select-input"
                >
                  <option value="Puppet">Managed by Puppet</option>
                  <option value="Ansible">Managed by Ansible</option>
                  <option value="Nagios">Monitored by Nagios</option>
                </select>
                <button type="submit" disabled={isSubmitting}>
                  {isSubmitting ? 'Adding...' : 'Register Service'}
                </button>
              </div>
            </form>
          </section>

          <section className="card full-width">
            <div className="card-header">
              <h3>Puppet &amp; Ansible Enforced Components</h3>
              <span className="item-count">{telemetry.services?.length || 0} Managed Units</span>
            </div>
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Component Name</th>
                  <th>Observed State</th>
                  <th>Automation Controller</th>
                  <th>Self-Healing Policy</th>
                </tr>
              </thead>
              <tbody>
                {telemetry.services && telemetry.services.map((s) => (
                  <tr key={s.id}>
                    <td><code>#{s.id}</code></td>
                    <td><strong>{s.service}</strong></td>
                    <td><span className="pill-ok">{s.status}</span></td>
                    <td><span className="pill-controller">{s.managedBy}</span></td>
                    <td className="policy-text">Auto-restart on drift / failure</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </section>

          <section className="card full-width chaos-card">
            <div className="card-header">
              <h3>🧪 Chaos Engineering &amp; Self-Healing Verification</h3>
            </div>
            <p>To demonstrate automated drift remediation live during evaluation:</p>
            <ol className="chaos-steps">
              <li>
                <strong>Simulate Failure:</strong> SSH to App Node and kill the backend:
                <pre><code>sudo systemctl stop springboot &amp;&amp; sudo rm -rf /var/www/html/*</code></pre>
              </li>
              <li>
                <strong>Observe Monitoring:</strong> Watch Nagios trigger <code>CRITICAL</code> and this dashboard show the offline alert banner.
              </li>
              <li>
                <strong>Self-Healing Recovery:</strong> Wait for Puppet's 30-minute run or trigger immediate convergence:
                <pre><code>sudo puppet agent -t</code></pre>
                Puppet immediately re-creates the static files, restarts Spring Boot, and Nagios returns to <code>OK</code>.
              </li>
            </ol>
          </section>
        </main>
      )}
    </div>
  );
}
