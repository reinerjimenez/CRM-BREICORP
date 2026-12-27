import { ServicesWorkspace } from '@/modules/services/workspace';

export default function ProfessionalServicesPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  return <ServicesWorkspace type="professional" searchParams={searchParams}/>;
}
