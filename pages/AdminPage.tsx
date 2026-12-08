import { getPortalRole, supabase } from '../utils/supabase/client';
import { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { AdminLogin } from '../components/admin/AdminLogin';
import { AdminDashboard } from '../components/admin/AdminDashboard';
import { LoginSelection } from '../components/admin/LoginSelection';
import { StudentDashboard } from '../components/student/StudentDashboard';
import { SponsorDashboard } from '../components/sponsor/SponsorDashboard';

interface AdminPageProps {
    darkMode: boolean;
    toggleDarkMode: () => void;
}

export function AdminPage({ darkMode, toggleDarkMode }: AdminPageProps) {
    const [isAuthenticated, setIsAuthenticated] = useState(false);
    const [userType, setUserType] = useState<'admin' | 'sponsor' | 'applicant'>('admin');
    const [selectedUserType, setSelectedUserType] = useState<'admin' | 'sponsor' | 'student' | null>(null);

    useEffect(() => {
        if (!supabase) return;
        let active = true;
        void supabase.auth.getUser().then(({ data, error }) => {
            const role = getPortalRole(data.user?.app_metadata.role);
            if (active && !error && role) {
                setUserType(role);
                if (data.user?.email) localStorage.setItem('userEmail', data.user.email);
                setIsAuthenticated(true);
            }
        }).catch(() => {});
        return () => { active = false; };
    }, []);

    const handleLogin = (success: boolean, type: 'admin' | 'sponsor' | 'applicant', userData?: { name?: string; email?: string }) => {
        if (!success) return;
        setUserType(type);
        if (userData?.name) localStorage.setItem('userName', userData.name);
        if (userData?.email) localStorage.setItem('userEmail', userData.email);
        setIsAuthenticated(true);
    };

    const handleLogout = async () => {
        setIsAuthenticated(false);
        localStorage.removeItem('userEmail');
        localStorage.removeItem('userName');
        if (supabase) await supabase.auth.signOut();
    };

    const handleSelectUserType = (type: 'admin' | 'sponsor' | 'student') => {
        setSelectedUserType(type);
    };

    const handleBackToSelection = () => {
        setSelectedUserType(null);
    };

    return (
        <div className={`min-h-screen pt-20 ${darkMode ? 'bg-[#0a1628]' : 'bg-gray-50'}`}>
            <AnimatePresence mode="wait">
                {!isAuthenticated ? (
                    selectedUserType === null ? (
                        <motion.div
                            key="selection"
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            exit={{ opacity: 0, y: -20 }}
                            transition={{ duration: 0.3 }}
                        >
                            <LoginSelection darkMode={darkMode} onSelectUserType={handleSelectUserType} />
                        </motion.div>
                    ) : (
                        <motion.div
                            key="login"
                            initial={{ opacity: 0, y: 20 }}
                            animate={{ opacity: 1, y: 0 }}
                            exit={{ opacity: 0, y: -20 }}
                            transition={{ duration: 0.3 }}
                        >
                            <AdminLogin
                                darkMode={darkMode}
                                toggleDarkMode={toggleDarkMode}
                                onLogin={handleLogin}
                                selectedUserType={selectedUserType}
                                onBack={handleBackToSelection}
                            />
                        </motion.div>
                    )
                ) : (
                    <motion.div
                        key="dashboard"
                        initial={{ opacity: 0, y: 20 }}
                        animate={{ opacity: 1, y: 0 }}
                        exit={{ opacity: 0, y: -20 }}
                        transition={{ duration: 0.3 }}
                    >
                        {userType === 'admin' ? (
                            <AdminDashboard darkMode={darkMode} toggleDarkMode={toggleDarkMode} onLogout={handleLogout} />
                        ) : userType === 'applicant' ? (
                            <StudentDashboard darkMode={darkMode} toggleDarkMode={toggleDarkMode} onLogout={handleLogout} />
                        ) : userType === 'sponsor' ? (
                            <SponsorDashboard darkMode={darkMode} toggleDarkMode={toggleDarkMode} onLogout={handleLogout} />
                        ) : (
                            <AdminDashboard darkMode={darkMode} toggleDarkMode={toggleDarkMode} onLogout={handleLogout} />
                        )}
                    </motion.div>
                )}
            </AnimatePresence>
        </div>
    );
}
